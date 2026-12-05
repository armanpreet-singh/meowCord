use std::{env, error::Error};

use livekit::{
    options::TrackPublishOptions,
    prelude::{LocalAudioTrack, LocalTrack, PlatformAudio, Room, RoomOptions, TrackSource},
};

type AppResult<T> = Result<T, Box<dyn Error>>;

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
    select_devices(&audio)?;

    let (room, mut events) = Room::connect(&url, &token, RoomOptions::default()).await?;
    println!("Connected to LiveKit room: {}", room.name());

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

    println!("Microphone track published. Waiting for room events.");
    println!("Press Ctrl+C to disconnect.");

    let shutdown_signal = tokio::signal::ctrl_c();
    tokio::pin!(shutdown_signal);

    loop {
        tokio::select! {
            signal = &mut shutdown_signal => {
                signal?;
                println!("Disconnect requested.");
                break;
            }
            event = events.recv() => {
                match event {
                    Some(event) => println!("LiveKit event: {event:?}"),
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
