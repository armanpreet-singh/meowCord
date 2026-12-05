use std::{cell::RefCell, error::Error, rc::Rc, time::Duration};

use tokio::{
    runtime::{Builder, Runtime},
    task::JoinHandle,
};

slint::include_modules!();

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
    let ui_weak = ui.as_weak();

    {
        let task_slot = Rc::clone(&task_slot);
        let runtime_handle = runtime_handle.clone();
        let ui_weak = ui_weak.clone();

        ui.on_start_task(move || {
            if let Some(previous_task) = task_slot.borrow_mut().take() {
                previous_task.abort();
            }

            if let Some(ui) = ui_weak.upgrade() {
                ui.set_status("Running on a Tokio worker thread...".into());
            }

            let ui_weak_for_result = ui_weak.clone();
            let task = runtime_handle.spawn(async move {
                tokio::time::sleep(Duration::from_secs(2)).await;

                // Slint components are updated only on the Slint event-loop thread.
                if let Err(error) = slint::invoke_from_event_loop(move || {
                    if let Some(ui) = ui_weak_for_result.upgrade() {
                        ui.set_status("Task completed. The UI remained responsive.".into());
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
        let ui_weak = ui_weak.clone();

        ui.on_cancel_task(move || {
            if let Some(task) = task_slot.borrow_mut().take() {
                task.abort();

                if let Some(ui) = ui_weak.upgrade() {
                    ui.set_status("Task cancelled.".into());
                }
            } else if let Some(ui) = ui_weak.upgrade() {
                ui.set_status("No running task to cancel.".into());
            }
        });
    }

    ui.run()?;

    // Stop outstanding work before shutting down the runtime.
    if let Some(task) = task_slot.borrow_mut().take() {
        task.abort();
    }

    drop(ui);
    runtime.shutdown_timeout(Duration::from_secs(2));

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::build_runtime;

    #[test]
    fn creates_a_tokio_runtime_and_runs_async_work() {
        let runtime = build_runtime().expect("Tokio runtime should initialize");
        assert_eq!(runtime.block_on(async { 21 * 2 }), 42);
    }
}
