use std::{
    cell::RefCell,
    error::Error,
    rc::Rc,
    sync::{
        atomic::{AtomicU64, Ordering},
        Arc,
    },
    time::Duration,
};

use tokio::{
    runtime::{Builder, Runtime},
    task::JoinHandle,
};

slint::include_modules!();

#[derive(Default)]
struct TaskLifecycle {
    next_id: AtomicU64,
    active_id: AtomicU64,
}

impl TaskLifecycle {
    fn start(&self) -> u64 {
        let task_id = self.next_id.fetch_add(1, Ordering::Relaxed).wrapping_add(1);
        self.active_id.store(task_id, Ordering::SeqCst);
        task_id
    }

    fn cancel(&self) -> bool {
        self.active_id.swap(0, Ordering::SeqCst) != 0
    }

    fn complete(&self, task_id: u64) -> bool {
        self.active_id
            .compare_exchange(task_id, 0, Ordering::SeqCst, Ordering::SeqCst)
            .is_ok()
    }
}

fn build_runtime() -> Result<Runtime, std::io::Error> {
    Builder::new_multi_thread()
        .worker_threads(1)
        .enable_time()
        .build()
}

fn main() -> Result<(), Box<dyn Error>> {
    let runtime = build_runtime()?;
    let runtime_handle = runtime.handle().clone();

    let ui = MainWindow::new()?;
    let task_slot: Rc<RefCell<Option<JoinHandle<()>>>> = Rc::new(RefCell::new(None));
    let lifecycle = Arc::new(TaskLifecycle::default());
    let ui_weak = ui.as_weak();

    {
        let task_slot = Rc::clone(&task_slot);
        let lifecycle = Arc::clone(&lifecycle);
        let runtime_handle = runtime_handle.clone();
        let ui_weak = ui_weak.clone();

        ui.on_start_task(move || {
            let task_id = lifecycle.start();

            if let Some(previous_task) = task_slot.borrow_mut().take() {
                previous_task.abort();
            }

            if let Some(ui) = ui_weak.upgrade() {
                ui.set_status("Running on a Tokio worker thread...".into());
            }

            let lifecycle_for_result = Arc::clone(&lifecycle);
            let ui_weak_for_result = ui_weak.clone();
            let task = runtime_handle.spawn(async move {
                tokio::time::sleep(Duration::from_secs(2)).await;

                // Slint components and lifecycle state are updated only on the
                // Slint event-loop thread. Stale completions are ignored.
                if let Err(error) = slint::invoke_from_event_loop(move || {
                    if lifecycle_for_result.complete(task_id) {
                        if let Some(ui) = ui_weak_for_result.upgrade() {
                            ui.set_status("Task completed. The UI remained responsive.".into());
                        }
                    }
                }) {
                    eprintln!("Could not dispatch task result to the Slint event loop: {error}");
                }
            });

            *task_slot.borrow_mut() = Some(task);
        });
    }

    {
        let task_slot = Rc::clone(&task_slot);
        let lifecycle = Arc::clone(&lifecycle);
        let ui_weak = ui_weak.clone();

        ui.on_cancel_task(move || {
            let was_running = lifecycle.cancel();

            if let Some(task) = task_slot.borrow_mut().take() {
                task.abort();
            }

            if let Some(ui) = ui_weak.upgrade() {
                if was_running {
                    ui.set_status("Task cancelled.".into());
                } else {
                    ui.set_status("No running task to cancel.".into());
                }
            }
        });
    }

    ui.run()?;

    // Invalidate queued results and stop outstanding work before shutting down.
    lifecycle.cancel();
    if let Some(task) = task_slot.borrow_mut().take() {
        task.abort();
    }

    drop(ui);
    runtime.shutdown_timeout(Duration::from_secs(2));

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{build_runtime, TaskLifecycle};

    #[test]
    fn creates_a_tokio_runtime_and_runs_async_work() {
        let runtime = build_runtime().expect("Tokio runtime should initialize");
        assert_eq!(runtime.block_on(async { 21 * 2 }), 42);
    }

    #[test]
    fn cancellation_invalidates_a_queued_completion() {
        let lifecycle = TaskLifecycle::default();
        let task_id = lifecycle.start();

        assert!(lifecycle.cancel());
        assert!(!lifecycle.complete(task_id));
        assert!(!lifecycle.cancel());
    }

    #[test]
    fn restarting_invalidates_the_previous_task_completion() {
        let lifecycle = TaskLifecycle::default();
        let first_task = lifecycle.start();
        let second_task = lifecycle.start();

        assert_ne!(first_task, second_task);
        assert!(!lifecycle.complete(first_task));
        assert!(lifecycle.complete(second_task));
    }

    #[test]
    fn completed_task_cannot_complete_twice_or_be_cancelled() {
        let lifecycle = TaskLifecycle::default();
        let task_id = lifecycle.start();

        assert!(lifecycle.complete(task_id));
        assert!(!lifecycle.complete(task_id));
        assert!(!lifecycle.cancel());
    }

    #[test]
    fn a_new_task_can_start_and_complete_after_cancellation() {
        let lifecycle = TaskLifecycle::default();
        let cancelled_task = lifecycle.start();

        assert!(lifecycle.cancel());

        let next_task = lifecycle.start();
        assert_ne!(cancelled_task, next_task);
        assert!(!lifecycle.complete(cancelled_task));
        assert!(lifecycle.complete(next_task));
    }

    #[test]
    fn cancelling_while_idle_reports_no_running_task() {
        let lifecycle = TaskLifecycle::default();
        assert!(!lifecycle.cancel());
    }
}
