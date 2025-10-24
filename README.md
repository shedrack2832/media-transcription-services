# Media Transcription Services

A content platform managing audio and video transcription workflows. Clients submit media for transcription with language preferences and formatting requirements. Transcribers register their language capabilities, complete orders, and build reputation scores based on client feedback.

## Workflow

Clients create orders specifying media files via content hash, source language, duration, and whether they need timecode sync or translation to another language. Platform owner assigns orders to qualified transcribers. Transcribers submit completed work with content hash references and word counts. Clients approve transcriptions and rate quality, which automatically updates transcriber reputation metrics.

## Technical Details

The approve-transcription function calculates rolling average quality scores using weighted arithmetic: multiply existing average by completed count, add new score, divide by incremented count. This pattern maintains accurate reputation without storing individual ratings. Media and transcription content are referenced by hash rather than stored directly on-chain.
