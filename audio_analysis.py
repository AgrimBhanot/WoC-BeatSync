
import librosa
import numpy as np
import time
import pygame

def analyze_audio(file_path):
    """
    Analyze the audio file to extract beat times.
    """
    # Load the audio file
    y, sr = librosa.load(file_path, sr=None)

    # Get tempo and beat frames
    tempo, beat_frames = librosa.beat.beat_track(y=y, sr=sr)
    beat_times = librosa.frames_to_time(beat_frames, sr=sr)

    print(f"Detected Tempo: {tempo} BPM")
    return beat_times

def get_tempo(file_path):
    """
    Extract the tempo (BPM) from the audio file.
    """
    y, sr = librosa.load(file_path, sr=None)
    tempo, _ = librosa.beat.beat_track(y=y, sr=sr)
    print(f"Detected Tempo: {tempo} BPM")
    return tempo

def get_rhythms(file_path):
    """
    Extract onset timings (rhythmic events) from the audio file.
    """
    y, sr = librosa.load(file_path, sr=None)
    onset_frames = librosa.onset.onset_detect(y=y, sr=sr, backtrack=True)
    onset_times = librosa.frames_to_time(onset_frames, sr=sr)
    print(f"Detected {len(onset_times)} rhythmic events (onsets).")
    return onset_times

def get_beat_times(file_path):
    """
    Extract beat times from the audio file.
    """
    y, sr = librosa.load(file_path, sr=None)
    _, beat_frames = librosa.beat.beat_track(y=y, sr=sr)
    beat_times = librosa.frames_to_time(beat_frames, sr=sr)
    print(f"Detected {len(beat_times)} beats.")
    return beat_times


def play_song_with_beats(file_path, beat_times):
    """
    Play the song and print the beat times as they occur.
    """
    # Initialize PyGame mixer
    pygame.mixer.init()
    pygame.mixer.music.load(file_path)

    # Start playing the song
    print("Playing song...")
    pygame.mixer.music.play()

    # Track start time
    start_time = time.time()

    # Loop through beat times
    for beat_time in beat_times:
        while time.time() - start_time < beat_time:
            time.sleep(0.01)  # Small sleep to avoid busy-waiting
        print(f"Beat at {beat_time:.2f} seconds!")

    # Wait for the song to finish
    while pygame.mixer.music.get_busy():
        time.sleep(0.1)

    print("Song playback finished.")

# Main execution
we_rollin = "WoC/Audios_Files/We Rollin - Djjohal.fm.mp3"

if __name__ == "__main__":
    file_path = we_rollin  # Replace with the path to your audio file
    beat_times = get_beat_times(file_path)
    rhythm_times = get_rhythms(file_path)
    tempo = get_tempo(file_path)
    
    play_song_with_beats(file_path, rhythm_times)
    play_song_with_beats(file_path, beat_times)
    play_song_with_beats(file_path, analyze_audio(file_path))




