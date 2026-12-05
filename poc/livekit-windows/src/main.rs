use std::{env, error::Error, io::BufRead};

use livekit::{
    options::TrackPublishOptions,
    prelude::{
        AudioProcessingOptions, LocalAudioTrack, LocalTrack, PlatformAudio, RemoteTrack, Room,
        RoomEvent, RoomOptions, TrackSource,
    },
};

type AppResult<T> = Result<T, Box<dyn Error>>;

#[derive(Debug, PartialEq, Eq)]
enum ConsoleCommand {
    Mute,
    Unmute,
    Toggle,
    Status,
    Help,
    Quit,
    Unknown(String),
}

fn parse_console_command(input: &str) -> ConsoleCommand {
    match input.trim().to_ascii_lowercase().as_str() {
        "mute" | "m" => ConsoleCommand::Mute,
        "unmute" | "u" => ConsoleCommand::Unmute,
        "toggle" | "t" => ConsoleCommand::Toggle,
        "status" | "s" => ConsoleCommand::Status,
        "help" | "h" | "?" => ConsoleCommand::Help,
        "quit" | "q" | "exit" => ConsoleCommand::Quit,
        command => ConsoleCommand::Unknown(command.to_string()),
    }
}

fn spawn_console_input() -> tokio::sync::mpsc::UnboundedReceiver<String> {
    let (sender, receiver) = tokio::sync::mpsc::unbounded_channel();

    std::thread::spawn(move || {
        let stdin = std::io::stdin();
        for line in stdin.lock().lines() {
            match line {
                Ok(line) => {
                    if sender.send(line).is_err() {
                        break;
                    }
                }
                Err(error) => {
                    eprintln!("Could not read console input: {error}");
                    break;
                }
            }
        }
    });

    receiver
}

fn print_console_help() {
    println!("Voice controls: mute (m), unmute (u), toggle (t), status (s), help (h), quit (q).");
}

fn print_usage() {
    println!(
        "meowCord LiveKit Windows PoC\n\
         Commands:\n\
           --list-devices  Enumerate Windows microphones and speakers\n\
           --join          Join a LiveKit room and publish the microphone\n\
         Environment for --join:\n\
           LIVEKIT_URL                 LiveKit server URL (wss://...)\n\
           LIVEKIT_TOKEN               Short-lived room-join token\n\
           MEOWCORD_MIC_DEVICE_ID      Optional recording device ID\n\
           MEOWCORD_SPEAKER_DEVICE_ID  Optional playout device ID"
    );
}

fn voice_processing_options() -> AudioProcessingOptions {
    AudioProcessingOptions {
        echo_cancellation: true,
        noise_suppression: true,
        auto_gain_control: true,
        // Windows desktop uses WebRTC's software audio processing module.
        prefer_hardware_processing: false,
    }
}

fn configure_voice_processing(audio: &PlatformAudio) -> AppResult<()> {
    let options = voice_processing_options();
    audio.configure_audio_processing(options)?;

    println!(
        "Voice processing configured: AEC={}, NS={}, AGC={}",
        options.echo_cancellation, options.noise_suppression, options.auto_gain_control
    );
    println!(
        "Hardware processing availability: AEC={}, NS={}, AGC={}",
        audio.is_hardware_aec_available(),
        audio.is_hardware_ns_available(),
        audio.is_hardware_agc_available()
    );
    println!("Windows desktop uses WebRTC software audio processing.");

    Ok(())
}

fn list_devices(audio: &PlatformAudio) {
    println!("Recording devices (microphones):");
    let recording_devices: Vec<_> = audio.recording_devices().collect();

    if recording_devices.is_empty() {
        println!("  (none detected)");
    }

    for device in &recording_devices {
        println!("  [{}] {} (ID: {})", device.index, device.name, device.id);
    }

    println!("\nPlayout devices (speakers):");
    let playout_devices: Vec<_> = audio.playout_devices().collect();

    if playout_devices.is_empty() {
        println!("  (none detected)");
    }

    for device in &playout_devices {
        println!("  [{}] {} (ID: {})", device.index, device.name, device.id);
    }
}

fn missing_device_error(device_type: &str, device_id: &str) -> std::io::Error {
    std::io::Error::new(
        std::io::ErrorKind::NotFound,
        format!("{device_type} device ID not found: {device_id}"),
    )
}

fn select_devices(audio: &PlatformAudio) -> AppResult<()> {
    if let Ok(device_id) = env::var("MEOWCORD_MIC_DEVICE_ID") {
        let devices: Vec<_> = audio.recording_devices().collect();
        let device = devices
            .iter()
            .find(|device| device.id.as_str() == device_id)
            .ok_or_else(|| missing_device_error("Microphone", &device_id))?;

        audio.set_recording_device(&device.id)?;
        println!("Selected microphone: {}", device.name);
    }

    if let Ok(device_id) = env::var("MEOWCORD_SPEAKER_DEVICE_ID") {
        let devices: Vec<_> = audio.playout_devices().collect();
        let device = devices
            .iter()
            .find(|device| device.id.as_str() == device_id)
            .ok_or_else(|| missing_device_error("Speaker", &device_id))?;

        audio.set_playout_device(&device.id)?;
        println!("Selected speaker: {}", device.name);
    }

    Ok(())
}

fn describe_room_event(event: &RoomEvent) -> String {
    match event {
        RoomEvent::ParticipantConnected(participant) => {
            format!("Remote participant joined: {:?}", participant.identity())
        }
        RoomEvent::ParticipantActive(participant) => {
            format!("Remote participant is active: {:?}", participant.identity())
        }
        RoomEvent::ParticipantDisconnected(participant) => {
            format!("Remote participant left: {:?}", participant.identity())
        }
        RoomEvent::TrackSubscribed {
            track: RemoteTrack::Audio(track),
            participant,
            ..
        } => format!(
            "Remote audio track subscribed from {:?} (track {:?}); PlatformAudio handles native speaker playout.",
            participant.identity(),
            track.sid()
        ),
        RoomEvent::TrackSubscribed {
            track: RemoteTrack::Video(track),
            participant,
            ..
        } => format!(
            "Remote video track subscribed from {:?} (track {:?}); video rendering is not part of this audio-only PoC.",
            participant.identity(),
            track.sid()
        ),
        RoomEvent::TrackUnsubscribed {
            track, participant, ..
        } => format!(
            "Remote {:?} track unsubscribed from {:?} (track {:?}).",
            track.kind(),
            participant.identity(),
            track.sid()
        ),
        RoomEvent::TrackSubscriptionFailed {
            participant,
            error,
            track_sid,
        } => format!(
            "Track subscription failed for {:?} (track {:?}): {error:?}",
            participant.identity(),
            track_sid
        ),
        RoomEvent::ConnectionStateChanged(state) => {
            format!("LiveKit connection state changed: {state:?}")
        }
        RoomEvent::Reconnecting => "LiveKit reconnecting.".to_string(),
        RoomEvent::Reconnected => "LiveKit reconnected.".to_string(),
        RoomEvent::Disconnected { reason } => {
            format!("LiveKit disconnected: {reason:?}")
        }
        RoomEvent::Connected {
            participants_with_tracks,
        } => format!(
            "Room connection is ready; {} existing remote participant(s) were present.",
            participants_with_tracks.len()
        ),
        RoomEvent::TrackMuted { participant, .. } => {
            format!("A track was muted for participant {:?}", participant.identity())
        }
        RoomEvent::TrackUnmuted { participant, .. } => {
            format!("A track was unmuted for participant {:?}", participant.identity())
        }
        RoomEvent::ActiveSpeakersChanged { speakers } => {
            format!("Active speaker count changed: {}", speakers.len())
        }
        // TokenRefreshed contains the refreshed token. Never print the event payload.
        RoomEvent::TokenRefreshed { .. } => {
            "LiveKit refreshed the room token; token value omitted from logs.".to_string()
        }
        // Other events may contain chat, transcription or arbitrary data. Avoid
        // dumping their payloads into logs.
        _ => "Other LiveKit room event received; payload omitted from logs.".to_string(),
    }
}

async fn join_room() -> AppResult<()> {
    let url = env::var("LIVEKIT_URL").map_err(|_| {
        std::io::Error::new(
            std::io::ErrorKind::NotFound,
            "LIVEKIT_URL is required when using --join",
        )
    })?;
    let token = env::var("LIVEKIT_TOKEN").map_err(|_| {
        std::io::Error::new(
            std::io::ErrorKind::NotFound,
            "LIVEKIT_TOKEN is required when using --join",
        )
    })?;

    // Create PlatformAudio before connecting and keep it alive for the room
    // so LiveKit's platform audio device module can capture and play audio.
    let audio = PlatformAudio::new()?;
    configure_voice_processing(&audio)?;
    select_devices(&audio)?;

    let mut room_options = RoomOptions::default();
    room_options.auto_subscribe = true;

    let (room, mut events) = Room::connect(&url, &token, room_options).await?;
    println!("Connected to LiveKit room: {}", room.name());
    println!("Remote track auto-subscription is enabled.");
    println!("Subscribed remote audio is routed through PlatformAudio's native speaker playout.");

    let microphone = LocalAudioTrack::create_audio_track("microphone", audio.rtc_source());

    room.local_participant()
        .publish_track(
            LocalTrack::Audio(microphone.clone()),
            TrackPublishOptions {
                source: TrackSource::Microphone,
                ..Default::default()
            },
        )
        .await?;

    println!("Microphone track published.");
    print_console_help();
    println!("Press Ctrl+C or enter quit to disconnect.");

    let mut console_commands = spawn_console_input();
    let shutdown_signal = tokio::signal::ctrl_c();
    tokio::pin!(shutdown_signal);

    loop {
        tokio::select! {
            signal = &mut shutdown_signal => {
                signal?;
                println!("Disconnect requested.");
                break;
            }
            command = console_commands.recv() => {
                match command {
                    Some(command) => match parse_console_command(&command) {
                        ConsoleCommand::Mute => {
                            microphone.mute();
                            println!("Microphone muted.");
                        }
                        ConsoleCommand::Unmute => {
                            microphone.unmute();
                            println!("Microphone unmuted.");
                        }
                        ConsoleCommand::Toggle => {
                            if microphone.is_muted() {
                                microphone.unmute();
                                println!("Microphone unmuted.");
                            } else {
                                microphone.mute();
                                println!("Microphone muted.");
                            }
                        }
                        ConsoleCommand::Status => {
                            println!(
                                "Microphone status: {}.",
                                if microphone.is_muted() { "muted" } else { "unmuted" }
                            );
                        }
                        ConsoleCommand::Help => print_console_help(),
                        ConsoleCommand::Quit => {
                            println!("Disconnect requested.");
                            break;
                        }
                        ConsoleCommand::Unknown(command) => {
                            if !command.is_empty() {
                                println!("Unknown command: {command}");
                            }
                            print_console_help();
                        }
                    },
                    None => {
                        println!("Console input closed. Disconnecting.");
                        break;
                    }
                }
            }
            event = events.recv() => {
                match event {
                    Some(event) => println!("{}", describe_room_event(&event)),
                    None => {
                        println!("LiveKit event stream closed.");
                        break;
                    }
                }
            }
        }
    }

    room.close().await?;
    drop(microphone);
    drop(audio);

    println!("Disconnected cleanly.");
    Ok(())
}

#[tokio::main]
async fn main() -> AppResult<()> {
    match env::args().nth(1).as_deref() {
        Some("--list-devices") => {
            let audio = PlatformAudio::new()?;
            configure_voice_processing(&audio)?;
            list_devices(&audio);
            Ok(())
        }
        Some("--join") => join_room().await,
        _ => {
            print_usage();
            Ok(())
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{
        describe_room_event, parse_console_command, voice_processing_options, ConsoleCommand,
    };
    use livekit::prelude::{AudioProcessingOptions, ConnectionState, RoomEvent};

    #[test]
    fn parses_microphone_control_commands() {
        assert_eq!(parse_console_command(" mute "), ConsoleCommand::Mute);
        assert_eq!(parse_console_command("U"), ConsoleCommand::Unmute);
        assert_eq!(parse_console_command("Toggle"), ConsoleCommand::Toggle);
        assert_eq!(parse_console_command("s"), ConsoleCommand::Status);
        assert_eq!(parse_console_command("?"), ConsoleCommand::Help);
        assert_eq!(parse_console_command("exit"), ConsoleCommand::Quit);
        assert_eq!(
            parse_console_command("unexpected"),
            ConsoleCommand::Unknown("unexpected".to_string())
        );
    }

    #[test]
    fn enables_software_voice_processing_defaults() {
        assert_eq!(
            voice_processing_options(),
            AudioProcessingOptions {
                echo_cancellation: true,
                noise_suppression: true,
                auto_gain_control: true,
                prefer_hardware_processing: false,
            }
        );
    }

    #[test]
    fn reports_connection_lifecycle_events() {
        assert!(describe_room_event(&RoomEvent::Reconnecting).contains("reconnecting"));
        assert!(describe_room_event(&RoomEvent::Reconnected).contains("reconnected"));
        assert!(describe_room_event(&RoomEvent::ConnectionStateChanged(
            ConnectionState::Connected
        ))
        .contains("Connected"));
    }

    #[test]
    fn never_logs_refreshed_room_tokens() {
        let message = describe_room_event(&RoomEvent::TokenRefreshed {
            token: "sensitive-test-token".to_string(),
        });

        assert!(message.contains("omitted"));
        assert!(!message.contains("sensitive-test-token"));
    }
}
