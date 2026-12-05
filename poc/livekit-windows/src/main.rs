use std::{env, error::Error, io::BufRead};

use livekit::{
    options::TrackPublishOptions,
    prelude::{
        AudioProcessingOptions, ConnectionState, LocalAudioTrack, LocalTrack, PlatformAudio,
        RemoteAudioTrack, RemoteTrack, Room, RoomEvent, RoomOptions, Track, TrackSource,
    },
};

type AppResult<T> = Result<T, Box<dyn Error>>;

#[derive(Debug, PartialEq, Eq)]
enum ConsoleCommand {
    Mute,
    Unmute,
    Toggle,
    SpeakerMute,
    SpeakerUnmute,
    SpeakerToggle,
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
        "speaker-mute" | "sm" => ConsoleCommand::SpeakerMute,
        "speaker-unmute" | "su" => ConsoleCommand::SpeakerUnmute,
        "speaker-toggle" | "st" => ConsoleCommand::SpeakerToggle,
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
    println!(
        "Voice controls: mute (m), unmute (u), toggle (t), speaker-mute (sm), \
         speaker-unmute (su), speaker-toggle (st), status (s), help (h), quit (q)."
    );
}

fn should_enable_remote_audio(speaker_muted: bool, remote_track_muted: bool) -> bool {
    !speaker_muted && !remote_track_muted
}

fn should_close_room_on_exit(connection_state: ConnectionState) -> bool {
    connection_state != ConnectionState::Disconnected
}

fn ensure_non_empty_env_value(name: &str, value: String) -> Result<String, std::io::Error> {
    if value.trim().is_empty() {
        return Err(std::io::Error::new(
            std::io::ErrorKind::InvalidInput,
            format!("{name} must not be empty when using --join"),
        ));
    }

    Ok(value)
}

async fn finish_room_shutdown(
    room: &Room,
    events: &mut tokio::sync::mpsc::UnboundedReceiver<RoomEvent>,
) -> AppResult<()> {
    if should_close_room_on_exit(room.connection_state()) {
        room.close().await?;
    } else {
        // The SDK starts its own close task for a non-client-initiated disconnect.
        // The event dispatcher is cleared only after that task has joined its workers,
        // so waiting for channel closure prevents dropping PlatformAudio too early.
        while events.recv().await.is_some() {}
    }

    Ok(())
}

fn set_remote_speaker_muted(tracks: &[(RemoteAudioTrack, bool)], speaker_muted: bool) {
    for (track, publisher_muted) in tracks {
        if should_enable_remote_audio(speaker_muted, *publisher_muted) {
            track.enable();
        } else {
            track.disable();
        }
    }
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
    let url = ensure_non_empty_env_value("LIVEKIT_URL", url)?;

    let token = env::var("LIVEKIT_TOKEN").map_err(|_| {
        std::io::Error::new(
            std::io::ErrorKind::NotFound,
            "LIVEKIT_TOKEN is required when using --join",
        )
    })?;
    let token = ensure_non_empty_env_value("LIVEKIT_TOKEN", token)?;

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

    let publish_result = room
        .local_participant()
        .publish_track(
            LocalTrack::Audio(microphone.clone()),
            TrackPublishOptions {
                source: TrackSource::Microphone,
                ..Default::default()
            },
        )
        .await;

    if let Err(error) = publish_result {
        println!("Microphone publication failed. Cleaning up the LiveKit session.");

        if let Err(cleanup_error) = finish_room_shutdown(&room, &mut events).await {
            eprintln!("Room cleanup also failed after microphone publication: {cleanup_error}");
        }

        drop(microphone);
        drop(audio);
        return Err(Box::new(error));
    }

    println!("Microphone track published.");
    print_console_help();
    println!("Press Ctrl+C or enter quit to disconnect.");

    let mut console_commands = spawn_console_input();
    let mut remote_audio_tracks: Vec<(RemoteAudioTrack, bool)> = Vec::new();
    let mut speaker_muted = false;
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
                        ConsoleCommand::SpeakerMute => {
                            speaker_muted = true;
                            set_remote_speaker_muted(&remote_audio_tracks, speaker_muted);
                            println!(
                                "Remote speaker output muted for {} subscribed audio track(s).",
                                remote_audio_tracks.len()
                            );
                        }
                        ConsoleCommand::SpeakerUnmute => {
                            speaker_muted = false;
                            set_remote_speaker_muted(&remote_audio_tracks, speaker_muted);
                            println!("Remote speaker output unmuted.");
                        }
                        ConsoleCommand::SpeakerToggle => {
                            speaker_muted = !speaker_muted;
                            set_remote_speaker_muted(&remote_audio_tracks, speaker_muted);
                            println!(
                                "Remote speaker output {}.",
                                if speaker_muted { "muted" } else { "unmuted" }
                            );
                        }
                        ConsoleCommand::Status => {
                            println!(
                                "Microphone: {}; speaker output: {}; subscribed remote audio tracks: {}.",
                                if microphone.is_muted() { "muted" } else { "unmuted" },
                                if speaker_muted { "muted" } else { "unmuted" },
                                remote_audio_tracks.len()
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
                    Some(event) => {
                        let room_disconnected =
                            matches!(&event, RoomEvent::Disconnected { .. });

                        match &event {
                            RoomEvent::TrackSubscribed {
                                track: RemoteTrack::Audio(track),
                                publication,
                                ..
                            } => {
                                let publisher_muted = publication.is_muted();
                                if let Some((_, muted)) = remote_audio_tracks
                                    .iter_mut()
                                    .find(|(existing, _)| existing.sid() == track.sid())
                                {
                                    *muted = publisher_muted;
                                } else {
                                    remote_audio_tracks.push((track.clone(), publisher_muted));
                                }

                                if should_enable_remote_audio(speaker_muted, publisher_muted) {
                                    track.enable();
                                } else {
                                    track.disable();
                                }
                            }
                            RoomEvent::TrackUnsubscribed {
                                track: RemoteTrack::Audio(track),
                                ..
                            } => {
                                remote_audio_tracks
                                    .retain(|(existing, _)| existing.sid() != track.sid());
                            }
                            RoomEvent::TrackMuted { publication, .. } => {
                                if let Some(Track::RemoteAudio(track)) = publication.track() {
                                    if let Some((_, muted)) = remote_audio_tracks
                                        .iter_mut()
                                        .find(|(existing, _)| existing.sid() == track.sid())
                                    {
                                        *muted = true;
                                    }
                                    track.disable();
                                }
                            }
                            RoomEvent::TrackUnmuted { publication, .. } => {
                                if let Some(Track::RemoteAudio(track)) = publication.track() {
                                    let publisher_muted = publication.is_muted();
                                    if let Some((_, muted)) = remote_audio_tracks
                                        .iter_mut()
                                        .find(|(existing, _)| existing.sid() == track.sid())
                                    {
                                        *muted = publisher_muted;
                                    }

                                    if should_enable_remote_audio(speaker_muted, publisher_muted) {
                                        track.enable();
                                    } else {
                                        track.disable();
                                    }
                                }
                            }
                            _ => {}
                        }
                        println!("{}", describe_room_event(&event));

                        if room_disconnected {
                            remote_audio_tracks.clear();
                            println!("Room disconnected. Waiting for LiveKit session cleanup.");
                            break;
                        }
                    }
                    None => {
                        println!("LiveKit event stream closed.");
                        break;
                    }
                }
            }
        }
    }

    finish_room_shutdown(&room, &mut events).await?;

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
        describe_room_event, ensure_non_empty_env_value, parse_console_command,
        should_close_room_on_exit, should_enable_remote_audio, voice_processing_options,
        ConnectionState, ConsoleCommand,
    };
    use livekit::prelude::{AudioProcessingOptions, RoomEvent};

    #[test]
    fn parses_microphone_control_commands() {
        assert_eq!(parse_console_command(" mute "), ConsoleCommand::Mute);
        assert_eq!(parse_console_command("U"), ConsoleCommand::Unmute);
        assert_eq!(parse_console_command("Toggle"), ConsoleCommand::Toggle);
        assert_eq!(parse_console_command("SM"), ConsoleCommand::SpeakerMute);
        assert_eq!(
            parse_console_command("speaker-unmute"),
            ConsoleCommand::SpeakerUnmute
        );
        assert_eq!(parse_console_command("st"), ConsoleCommand::SpeakerToggle);
        assert_eq!(parse_console_command("s"), ConsoleCommand::Status);
        assert_eq!(parse_console_command("?"), ConsoleCommand::Help);
        assert_eq!(parse_console_command("exit"), ConsoleCommand::Quit);
        assert_eq!(
            parse_console_command("unexpected"),
            ConsoleCommand::Unknown("unexpected".to_string())
        );
    }

    #[test]
    fn remote_audio_is_enabled_only_when_speaker_and_remote_track_are_unmuted() {
        assert!(should_enable_remote_audio(false, false));
        assert!(!should_enable_remote_audio(true, false));
        assert!(!should_enable_remote_audio(false, true));
        assert!(!should_enable_remote_audio(true, true));
    }

    #[test]
    fn rejects_missing_or_whitespace_only_configuration_values() {
        let whitespace = " \\t\\n ";
        let url_error = ensure_non_empty_env_value("LIVEKIT_URL", whitespace.to_string())
            .expect_err("whitespace-only URL should be rejected");
        assert_eq!(url_error.kind(), std::io::ErrorKind::InvalidInput);
        assert!(url_error.to_string().contains("LIVEKIT_URL"));
        assert!(!url_error.to_string().contains(whitespace));

        let token_error = ensure_non_empty_env_value("LIVEKIT_TOKEN", whitespace.to_string())
            .expect_err("whitespace-only token should be rejected");
        assert_eq!(token_error.kind(), std::io::ErrorKind::InvalidInput);
        assert!(token_error.to_string().contains("LIVEKIT_TOKEN"));
        assert!(!token_error.to_string().contains(whitespace));
    }

    #[test]
    fn preserves_non_empty_configuration_values_exactly() {
        let url = "wss://livekit.example.test".to_string();
        assert_eq!(
            ensure_non_empty_env_value("LIVEKIT_URL", url.clone()).unwrap(),
            url
        );

        let token = "header.payload.signature".to_string();
        assert_eq!(
            ensure_non_empty_env_value("LIVEKIT_TOKEN", token.clone()).unwrap(),
            token
        );
    }

    #[test]
    fn closes_connected_or_reconnecting_rooms_on_exit() {
        assert!(should_close_room_on_exit(ConnectionState::Connected));
        assert!(should_close_room_on_exit(ConnectionState::Reconnecting));
        assert!(!should_close_room_on_exit(ConnectionState::Disconnected));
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
