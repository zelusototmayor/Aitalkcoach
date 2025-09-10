# SpokenLab

SpokenLab is a Rails 8.0 application for recording, analyzing, and reviewing voice/video sessions with automatic filler word detection and speech metrics calculation.

## Features

- **Record or Upload**: Record audio/video directly in the browser (up to 180s) or upload existing media files
- **Speech Analysis**: Automatic audio extraction, transcription via Deepgram, and filler word detection
- **Multi-language Support**: English and Portuguese filler word detection
- **Interactive Review**: Click-to-seek playback with filler word highlighting and timeline visualization
- **Speech Metrics**: WPM, pause analysis, filler rate, and detailed statistics
- **Export**: Download processed audio (WAV) and export analysis data (JSON)

## Prerequisites

- Ruby 3.3+
- Node.js and Yarn
- FFmpeg (for audio processing)
- Deepgram API account

### Installing FFmpeg

**macOS (Homebrew):**
```bash
brew install ffmpeg
```

**Ubuntu/Debian:**
```bash
sudo apt update
sudo apt install ffmpeg
```

**Windows:**
Download from [https://ffmpeg.org/download.html](https://ffmpeg.org/download.html)

## Setup

1. **Clone and setup the application:**
   ```bash
   cd SpokenLab
   cp .env.example .env
   ```

2. **Configure environment variables:**
   Edit `.env` and set your Deepgram API key:
   ```
   DEEPGRAM_API_KEY=your_deepgram_api_key_here
   DEEPGRAM_MODEL=nova-3
   MAX_RECORD_SECONDS=180
   RAILS_HOST=http://localhost:3000
   ```

3. **Install dependencies:**
   ```bash
   bundle install
   ```

4. **Setup database:**
   ```bash
   bin/rails db:setup
   ```

5. **Start the application:**
   ```bash
   bin/rails server
   ```

6. **Start background job processor (in another terminal):**
   ```bash
   bin/jobs
   ```

The application will be available at `http://localhost:3000`.

## Usage

### Recording Sessions

1. Visit the home page and click "New Session"
2. Choose between "Record" or "Upload" tabs
3. For recording:
   - Select "Record Audio" or "Record Video"
   - Grant browser permissions for microphone/camera
   - Record up to 180 seconds (auto-stops at limit)
   - Review and submit with a title and language selection
4. For upload:
   - Choose a media file (MP4, AVI, MOV, MP3, WAV, etc.)
   - Set title and language
   - Submit for processing

### Review and Analysis

- Sessions are automatically processed in the background
- View processing status on the session detail page
- Once complete, review features include:
  - Media playback with timeline showing filler positions
  - Interactive transcript with filler word highlighting
  - Speech metrics (WPM, filler rate, pause analysis)
  - Click any filler timestamp to jump to that position
  - Download processed audio or export analysis JSON

## Architecture

### Models
- **Session**: Core model storing session metadata and analysis results
- Active Storage attachments for original media and extracted audio

### Background Processing
- **Sessions::ProcessorJob**: Handles audio extraction, transcription, and analysis
- Uses FFmpeg for audio normalization (mono, 16kHz WAV)
- Integrates with Deepgram STT API with filler word detection enabled
- Implements custom filler detection for English and Portuguese

### Frontend
- Vanilla Rails views with minimal styling
- Stimulus controllers for:
  - `recorder_controller.js`: Browser media recording
  - `player_controller.js`: Media playback with timeline
  - `transcript_controller.js`: Interactive transcript highlighting

### API Endpoints
- `GET /api/sessions/:id/timeline`: Returns words, fillers, and metrics for player
- `GET /api/sessions/:id/export`: Downloads complete analysis as JSON

## Filler Word Detection

### English
**Singles**: uh, um, hmm, ah, huh, hm, like, actually, basically, literally, kinda, sorta, you-know  
**Phrases**: "you know", "i mean", "kind of", "so yeah"

### Portuguese
**Singles**: é, eeh, hã, pá, bem, pois, tipo, pronto, assim, então, ok  
**Phrases**: "ok pronto", "tá bem", "está bem", "tipo assim"

The system handles stretched variants (e.g., "uhhhh" → "uh", "éééé" → "é") automatically.

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| DEEPGRAM_API_KEY | - | Your Deepgram API key (required) |
| DEEPGRAM_MODEL | nova-3 | Deepgram model to use |
| MAX_RECORD_SECONDS | 180 | Maximum recording duration |
| RAILS_HOST | http://localhost:3000 | Host URL for the application |

### Database
- Uses SQLite for all environments by default
- For production, consider migrating to PostgreSQL
- Active Storage configured for local disk storage

## Testing

Run the test suite:
```bash
bundle exec rspec
```

Key test coverage:
- Session model validations and methods
- Background job processing logic
- API endpoint responses
- Filler detection algorithms

## Development

### Routes
```bash
bin/rails routes
```

Key routes:
- `GET /` - Sessions index (root)
- `GET /sessions/new` - New session form
- `POST /sessions` - Create session
- `GET /sessions/:id` - Session details
- `GET /api/sessions/:id/timeline` - Timeline data
- `GET /api/sessions/:id/export` - Export analysis

### Browser Compatibility
Media recording requires modern browsers with MediaRecorder API support:
- Chrome 47+
- Firefox 29+
- Safari 14.1+
- Edge 79+

### Background Jobs
Uses Solid Queue for job processing. In production, ensure proper job monitoring and error handling.

## Deployment Notes

### Production Considerations
1. **Database**: Migrate from SQLite to PostgreSQL
2. **Storage**: Configure Active Storage for cloud storage (S3, etc.)
3. **Jobs**: Monitor Solid Queue performance and scaling
4. **Security**: Implement authentication and authorization
5. **Performance**: Add caching for session analysis data

### Environment Setup
```bash
# Production environment variables
RAILS_ENV=production
DATABASE_URL=postgresql://...
DEEPGRAM_API_KEY=your_production_key
RAILS_HOST=https://your-domain.com
```

## API Documentation

### Timeline API
`GET /api/sessions/:id/timeline`

Returns session analysis data for the player interface.

**Response:**
```json
{
  "duration_ms": 12345,
  "words": [
    {
      "t": "hello",
      "start_ms": 100,
      "end_ms": 500,
      "conf": 0.95
    }
  ],
  "fillers": [
    {
      "term": "um",
      "start_ms": 1000,
      "end_ms": 1200
    }
  ],
  "metrics": {
    "words_count": 150,
    "wpm": 125,
    "filler_count": 5,
    "filler_rate": 0.033,
    "pause_ratio": 0.15,
    "avg_pause_ms": 300
  }
}
```

### Export API
`GET /api/sessions/:id/export`

Downloads complete analysis data as JSON file.

## Troubleshooting

### Common Issues

**FFmpeg not found:**
- Ensure FFmpeg is installed and in your PATH
- Test with `ffmpeg -version`

**Deepgram API errors:**
- Verify your API key is correct
- Check your Deepgram account usage/limits
- Ensure stable internet connection

**Recording not working:**
- Check browser permissions for microphone/camera
- Use HTTPS in production (required for getUserMedia)
- Verify browser compatibility

**Background jobs not processing:**
- Ensure `bin/jobs` is running
- Check Rails logs for error messages
- Verify database connectivity

### Logs
Monitor application logs for processing details:
```bash
tail -f log/development.log
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is available as open source under the terms of the MIT License.
