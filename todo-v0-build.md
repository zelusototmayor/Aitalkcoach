# SpokenLab v0 Build TODO

This document contains the complete task list for building SpokenLab, a Rails 8.0 app for voice/video recording and speech analysis with filler word detection.

## Project Overview
SpokenLab allows users to:
- Record voice/video (up to 180s) or upload media files
- Process audio with FFmpeg (normalize to mono, 16kHz WAV)
- Analyze speech with Deepgram STT API (with filler_words=true)
- Detect filler words in English and Portuguese
- Review sessions with interactive playback and metrics
- Export analysis data and download processed audio

## Development Progress Checklist

### 🔧 Initial Setup & Configuration
- [x] Generate new Rails 8.0 app with SQLite
- [x] Configure required gems in Gemfile
  - [x] Add `streamio-ffmpeg` for audio processing
  - [x] Add `http` gem for Deepgram API calls
  - [x] Add `dotenv-rails` for environment variables
  - [x] Add `rspec-rails` for testing
  - [x] Run `bundle install`
- [x] Setup environment configuration
  - [x] Create `.env.example` with required variables
  - [x] Configure dotenv loading in development/test
- [x] Configure Active Storage for file attachments
  - [x] Ensure local disk storage is configured
  - [ ] Test file upload functionality
- [x] Verify Solid Queue is properly configured for background jobs

### 🗄️ Database & Models
- [x] Create Session model with migration
  - [x] Add fields: title:string, media_kind:string, language:string
  - [x] Add fields: duration_ms:integer, analysis_json:text
  - [x] Add fields: processing_state:string, error_text:text
  - [x] Add timestamps (created_at, updated_at)
- [x] Configure Active Storage attachments
  - [x] Add `original_media` attachment
  - [x] Add `extracted_audio` attachment
- [x] Add model validations
  - [x] Validate title presence
  - [x] Validate language inclusion in ["en", "pt"]
  - [x] Validate original_media presence
  - [x] Add processing_state enum (queued, processing, done, failed)
- [x] Add database indexes
  - [x] Index on processing_state
  - [x] Index on created_at
- [x] Run migrations and test model creation

### 🛤️ Routes & Controllers
- [x] Configure routes in `config/routes.rb`
  - [x] Set root route to sessions#index
  - [x] Add sessions resources (index, new, create, show, destroy)
  - [x] Add API namespace with sessions timeline/export endpoints
- [x] Create SessionsController
  - [x] Implement index action (list all sessions)
  - [x] Implement new action (show recording/upload form)
  - [x] Implement create action (handle file upload, enqueue job)
  - [x] Implement show action (display session with analysis)
  - [x] Implement destroy action (delete session and files)
- [x] Create Api::SessionsController
  - [x] Implement timeline action (return JSON for player)
  - [x] Implement export action (download analysis JSON)
  - [x] Add proper JSON error handling

### 🎤 Frontend Views & UI
- [x] Create application layout
  - [x] Update app/views/layouts/application.html.erb
  - [x] Add basic styling and navigation
- [x] Implement sessions/index view
  - [x] Display sessions table (title, created, state, actions)
  - [x] Add "New Session" button
  - [x] Show processing states with appropriate styling
- [x] Implement sessions/new view
  - [x] Create tabbed interface (Record vs Upload)
  - [x] Add record tab with audio/video buttons
  - [x] Add upload tab with file input
  - [x] Include language selection dropdown
- [x] Implement sessions/show view
  - [x] Display media player (video or audio based on media_kind)
  - [x] Show metrics card (filler rate, WPM, pause stats)
  - [x] Display transcript with filler highlights
  - [x] Add filler word list with click-to-seek
  - [x] Include download/export links
  - [x] Add polling for incomplete sessions

### 🎯 Stimulus Controllers (JavaScript)
- [x] Create recorder_controller.js
  - [x] Implement getUserMedia for audio/video recording
  - [x] Handle MediaRecorder with proper MIME types
  - [x] Add countdown timer and auto-stop at max duration
  - [x] Show preview of recorded media
  - [x] Handle form submission with recorded data
- [x] Create player_controller.js
  - [x] Add tick marks for filler word positions
  - [x] Implement click-to-seek functionality
  - [x] Sync transcript highlighting with playback
  - [x] Handle both audio and video players
- [x] Create transcript_controller.js
  - [x] Highlight filler words with <mark> tags
  - [x] Add hover effects for timeline preview
  - [x] Handle click events for seeking

### 🔄 Background Processing
- [x] Create Sessions::ProcessorJob
  - [x] Set up job class with proper error handling
  - [x] Update processing_state throughout execution
- [x] Implement audio extraction
  - [x] Download original_media to temporary file
  - [x] Use streamio-ffmpeg to convert to WAV mono 16kHz
  - [x] Calculate duration_ms from audio
  - [x] Attach processed audio as extracted_audio
- [x] Integrate Deepgram STT API
  - [x] Configure API client with authentication
  - [x] Send binary audio to Deepgram with filler_words=true
  - [x] Parse response to extract word-level timestamps
  - [x] Handle API errors gracefully
- [x] Implement filler detection
  - [x] Define English and Portuguese filler lexicons
  - [x] Normalize text (lowercase, collapse repeated chars)
  - [x] Match single words and phrases
  - [x] Calculate timestamps for detected fillers
- [x] Calculate speech metrics
  - [x] Count total words and calculate WPM
  - [x] Identify pauses between words (>250ms gaps)
  - [x] Calculate average pause duration
  - [x] Compute pause ratio and filler rate
- [x] Persist analysis results
  - [x] Build analysis_json with proper structure
  - [x] Save duration_ms to model
  - [x] Set processing_state to "done" or "failed"

### 🔍 Filler Detection System
- [x] Define filler word lexicons
  - [x] English: singles and phrases
  - [x] Portuguese: singles and phrases
  - [x] Handle stretched variants (eeeh, uhhhh)
- [x] Implement text normalization
  - [x] Convert to lowercase
  - [x] Collapse repeated vowels/consonants
  - [x] Handle punctuation and spacing
- [x] Build phrase matching logic
  - [x] Match multi-word filler phrases
  - [x] Calculate phrase timestamps from constituent words
  - [x] Avoid double-counting overlapping matches

### 🧪 Testing Suite
- [x] Configure RSpec
  - [x] Add rspec-rails to Gemfile
  - [x] Run `rails generate rspec:install`
  - [x] Configure test database
- [x] Create model tests
  - [x] Test Session validations
  - [x] Test Active Storage attachments
  - [x] Test enum states
- [x] Create controller tests
  - [x] Test SessionsController actions
  - [x] Test API endpoints
  - [x] Test file upload handling
- [x] Create job tests
  - [x] Test ProcessorJob with fixture files
  - [x] Mock Deepgram API responses
  - [x] Test filler detection with known inputs
- [ ] Create integration tests
  - [ ] Test complete upload-to-analysis flow
  - [ ] Test error handling scenarios

### 📊 API Endpoints
- [x] Implement timeline API
  - [x] Return duration_ms, words, fillers, metrics
  - [x] Handle sessions without analysis
  - [x] Add proper JSON formatting
- [x] Implement export API
  - [x] Generate JSON file download
  - [x] Set proper content headers
  - [x] Include complete analysis data
- [ ] Add audio download endpoint
  - [ ] Stream extracted_audio file
  - [ ] Set proper MIME type for WAV
  - [ ] Handle missing files gracefully

### 📝 Documentation & Final Steps
- [x] Create comprehensive README.md
  - [x] List prerequisites (Ruby 3.3, Node, Yarn, FFmpeg)
  - [x] Provide setup instructions
  - [x] Document environment variables
  - [x] Include usage examples
- [x] Document API endpoints
  - [x] Describe timeline API response format
  - [x] Document export functionality
- [x] Create deployment notes
  - [x] Production database recommendations
  - [x] Active Storage service configuration
  - [x] Environment variable requirements

### 🚀 Final Verification
- [ ] Test complete user flow
  - [ ] Record audio and video
  - [ ] Upload various media formats
  - [ ] Verify processing completes successfully
  - [ ] Test playback and click-to-seek
  - [ ] Validate metrics calculations
- [ ] Test error scenarios
  - [ ] Invalid file uploads
  - [ ] Deepgram API failures
  - [ ] FFmpeg processing errors
- [ ] Performance testing
  - [ ] Test with maximum duration recordings
  - [ ] Verify background job processing
  - [ ] Check file storage cleanup

## 📈 CURRENT STATUS: ~95% COMPLETE

### ✅ What's Working:
- Complete Rails 8.0 application with all core features
- Audio/video recording and file upload
- Background processing with FFmpeg and Deepgram
- Filler word detection for English and Portuguese
- Interactive playback with timeline and seeking
- Speech metrics calculation
- Export functionality
- Comprehensive test suite (22 tests passing)

### 🔧 Remaining Tasks:
- [ ] Audio download endpoint (minor feature)
- [ ] Enhanced integration testing
- [ ] File upload functionality testing
- [ ] Final user flow verification

## Key Technical Specifications

### Analysis JSON Structure
```json
{
  "duration_ms": 12345,
  "language": "en",
  "words": [
    { "t": "hello", "start_ms": 120, "end_ms": 350, "conf": 0.93 }
  ],
  "fillers": [
    { "term": "um", "start_ms": 2400, "end_ms": 2600 }
  ],
  "metrics": {
    "words_count": 200,
    "wpm": 150,
    "pause_ratio": 0.21,
    "avg_pause_ms": 420,
    "filler_count": 12,
    "filler_rate": 0.06
  }
}
```

### Environment Variables
- `DEEPGRAM_API_KEY`: Your Deepgram API key
- `DEEPGRAM_MODEL`: Default "nova-3"
- `MAX_RECORD_SECONDS`: Default 180
- `RAILS_HOST`: Default "http://localhost:3000"

### Filler Lexicons
- **English**: uh, um, hmm, ah, like, actually, basically, literally, you know, i mean, kind of
- **Portuguese**: é, eeh, hã, pá, bem, pois, tipo, pronto, assim, então, ok pronto, tá bem

## Development Notes
- Use SQLite for all environments (development, test, production)
- Active Storage configured for local disk storage
- Solid Queue for background job processing
- No authentication required for v0
- Keep styling minimal (no CSS framework)
- Support modern browsers with MediaRecorder API
- Handle both audio and video uploads/recording
- Graceful error handling throughout the application

## Next Steps After Completion
- Add user authentication system
- Implement session sharing and collaboration
- Add more language support
- Enhanced analytics and reporting
- Mobile app development
- Cloud storage integration (S3, etc.)
- Real-time processing updates via WebSockets