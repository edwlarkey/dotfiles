#!/mnt/scratch/subs/.venv/bin/python
import argparse
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from faster_whisper import WhisperModel

# Default to English transcription. Auto-detect is what caused whole-file
# language switches when the first window was music, silence, or a false match.
DEFAULT_LANGUAGE = "en"
DEFAULT_MODEL = "large-v3-turbo"
SAMPLE_RATE = 16000
MEDIA_EXTS = {
    ".mkv",
    ".mp4",
    ".m4v",
    ".avi",
    ".mov",
    ".webm",
    ".ts",
    ".m4a",
    ".mp3",
    ".wav",
    ".flac",
    ".ogg",
    ".aac",
}


def format_time(seconds):
    """Format seconds as SRT timestamp (HH:MM:SS,mmm)."""
    total_ms = max(0, int(round(seconds * 1000)))
    hours, remainder = divmod(total_ms, 3_600_000)
    minutes, remainder = divmod(remainder, 60_000)
    secs, milliseconds = divmod(remainder, 1000)
    return f"{hours:02d}:{minutes:02d}:{secs:02d},{milliseconds:03d}"


def wrap_caption(text, max_chars=42):
    """Wrap a caption to ~two subtitle lines."""
    words = text.split()
    if not words:
        return text

    lines = []
    current = words[0]
    for word in words[1:]:
        if len(current) + 1 + len(word) <= max_chars:
            current = f"{current} {word}"
        else:
            lines.append(current)
            current = word
    lines.append(current)

    if len(lines) <= 2:
        return "\n".join(lines)
    # Keep SRT cues to two lines; leftover words stay on line 2.
    return f"{lines[0]}\n{' '.join(lines[1:])}"


def load_audio(path, sampling_rate=SAMPLE_RATE):
    """Decode audio with ffmpeg so we never hit the PyAV 19 / faster-whisper bug."""
    cmd = [
        "ffmpeg",
        "-nostdin",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        os.fspath(path),
        "-f",
        "s16le",
        "-acodec",
        "pcm_s16le",
        "-ac",
        "1",
        "-ar",
        str(sampling_rate),
        "-",
    ]
    result = subprocess.run(cmd, capture_output=True, check=False)
    if result.returncode != 0 or not result.stdout:
        err = result.stderr.decode("utf-8", "replace").strip() or "ffmpeg failed"
        raise RuntimeError(err)
    return np.frombuffer(result.stdout, dtype=np.int16).astype(np.float32) / 32768.0


def collect_inputs(paths):
    """Resolve files and directories to absolute media paths."""
    files = []
    for raw in paths:
        path = Path(raw).expanduser()
        if path.is_dir():
            found = sorted(
                f
                for f in path.rglob("*")
                if f.is_file()
                and f.suffix.lower() in MEDIA_EXTS
                and ".venv" not in f.parts
            )
            if not found:
                print(f"No media files found in: {path}")
            files.extend(found)
        elif path.is_file():
            files.append(path)
        else:
            print(f"File not found: {raw}")

    unique = []
    seen = set()
    for path in files:
        resolved = path.resolve()
        if resolved not in seen:
            seen.add(resolved)
            unique.append(resolved)
    return unique


def subtitle_language(language, task, detected=None):
    """ISO code Jellyfin reads from the filename (Video.en.srt)."""
    if task == "translate":
        return "en"
    return language or detected or "en"


def srt_path_for(video_path, language_code):
    """Jellyfin only labels the track if the language is in the filename."""
    return video_path.with_name(f"{video_path.stem}.{language_code}.srt")


def transcribe_video(model, input_file, language, task):
    input_file = Path(input_file).resolve()
    print(f"Transcribing {input_file} (language={language or 'auto'}, task={task})...")

    audio = load_audio(input_file)
    segments, info = model.transcribe(
        audio,
        language=language,
        task=task,
        beam_size=5,
        vad_filter=True,
        vad_parameters={"min_silence_duration_ms": 500},
        # A wrong-language (or repetitive) window used to poison every later
        # window. Independent windows stay in the forced language.
        condition_on_previous_text=False,
        no_speech_threshold=0.6,
    )

    lang = subtitle_language(language, task, info.language)
    srt_filename = srt_path_for(input_file, lang)
    print(
        f"Language: {info.language} "
        f"(probability {info.language_probability:.2f}) -> {srt_filename.name}"
    )

    index = 0
    with open(srt_filename, "w", encoding="utf-8") as srt_file:
        for segment in segments:
            text = segment.text.strip()
            if not text:
                continue

            index += 1
            start_time = format_time(segment.start)
            end_time = format_time(segment.end)
            caption = wrap_caption(text)
            block = f"{index}\n{start_time} --> {end_time}\n{caption}\n\n"
            print(block, end="")
            srt_file.write(block)
            srt_file.flush()  # don't lose data if it crashes midway

    print(f"Wrote {srt_filename} ({index} cues)")


def resolve_device(device):
    if device != "auto":
        return device
    try:
        import ctranslate2

        if ctranslate2.get_cuda_device_count() > 0:
            return "cuda"
    except Exception:
        pass
    return "cpu"


def main():
    parser = argparse.ArgumentParser(
        description="Transcribe audio from video files and generate English SRT files."
    )
    parser.add_argument(
        "inputs",
        nargs="+",
        help="Video/audio file(s) or directories. Writes Video.en.srt next to each file for Jellyfin.",
    )
    parser.add_argument(
        "--language",
        default=DEFAULT_LANGUAGE,
        help="ISO 639-1 code. Default: en (forced). Pass 'auto' to detect.",
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_MODEL,
        help="Whisper model: tiny, base, small, medium, large-v3, large-v3-turbo. Default: large-v3-turbo",
    )
    parser.add_argument(
        "--device",
        default="cpu",
        choices=["cpu", "cuda", "auto"],
        help="Inference device. Default: cpu",
    )
    parser.add_argument(
        "--translate",
        action="store_true",
        help="Translate speech into English (use when the audio is not English)",
    )
    parser.add_argument(
        "--threads",
        type=int,
        default=os.cpu_count() or 4,
        help="CPU threads (ignored on CUDA)",
    )

    args = parser.parse_args()
    input_files = collect_inputs(args.inputs)
    if not input_files:
        print("No files to transcribe.")
        sys.exit(1)

    language = None if args.language.lower() == "auto" else args.language
    task = "translate" if args.translate else "transcribe"
    device = resolve_device(args.device)
    compute_type = "float16" if device == "cuda" else "int8"

    # Load once and reuse across files; constructing WhisperModel is expensive.
    model = WhisperModel(
        args.model,
        device=device,
        cpu_threads=args.threads,
        compute_type=compute_type,
    )

    failed = 0
    for input_file in input_files:
        try:
            transcribe_video(model, input_file, language, task)
        except Exception as exc:
            failed += 1
            print(f"Failed {input_file}: {exc}")

    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
