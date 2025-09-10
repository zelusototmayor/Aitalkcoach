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
- [ ] Configure required gems in Gemfile
  - [ ] Add `streamio-ffmpeg` for audio processing
  - [ ] Add `http` gem for Deepgram API calls
  - [ ] Add `dotenv-rails` for environment variables
  - [ ] Add `rspec-rails` for testing
  - [ ] Run `bundle install`
- [ ] Setup environment configuration
  - [ ] Create `.env.example` with required variables
  - [ ] Configure dotenv loading in development/test
- [ ] Configure Active Storage for file attachments
  - [ ] Ensure local disk storage is configured
  - [ ] Test file upload functionality
- [ ] Verify Solid Queue is properly configured for background jobs

### 🗄️ Database & Models
- [ ] Create Session model with migration
  - [ ] Add fields: title:string, media_kind:string, language:string
  - [ ] Add fields: duration_ms:integer, analysis_json:text
  - [ ] Add fields: processing_state:string, error_text:text
  - [ ] Add timestamps (created_at, updated_at)
- [ ] Configure Active Storage attachments
  - [ ] Add `original_media` attachment
  - [ ] Add `extracted_audio` attachment
- [ ] Add model validations
  - [ ] Validate title presence
  - [ ] Validate language inclusion in ["en", "pt"]
  - [ ] Validate original_media presence
  - [ ] Add processing_state enum (queued, processing, done, failed)
- [ ] Add database indexes
  - [ ] Index on processing_state
  - [ ] Index on created_at
- [ ] Run migrations and test model creation

### 🛤️ Routes & Controllers
- [ ] Configure routes in `config/routes.rb`
  - [ ] Set root route to sessions#index
  - [ ] Add sessions resources (index, new, create, show, destroy)
  - [ ] Add API namespace with sessions timeline/export endpoints
- [ ] Create SessionsController
  - [ ] Implement index action (list all sessions)
  - [ ] Implement new action (show recording/upload form)
  - [ ] Implement create action (handle file upload, enqueue job)
  - [ ] Implement show action (display session with analysis)
  - [ ] Implement destroy action (delete session and files)
- [ ] Create Api::SessionsController
  - [ ] Implement timeline action (return JSON for player)
  - [ ] Implement export action (download analysis JSON)
  - [ ] Add proper JSON error handling

### 🎤 Frontend Views & UI
- [ ] Create application layout
  - [ ] Update app/views/layouts/application.html.erb
  - [ ] Add basic styling and navigation
- [ ] Implement sessions/index view
  - [ ] Display sessions table (title, created, state, actions)
  - [ ] Add "New Session" button
  - [ ] Show processing states with appropriate styling
- [ ] Implement sessions/new view
  - [ ] Create tabbed interface (Record vs Upload)
  - [ ] Add record tab with audio/video buttons
  - [ ] Add upload tab with file input
  - [ ] Include language selection dropdown
- [ ] Implement sessions/show view
  - [ ] Display media player (video or audio based on media_kind)
  - [ ] Show metrics card (filler rate, WPM, pause stats)
  - [ ] Display transcript with filler highlights
  - [ ] Add filler word list with click-to-seek
  - [ ] Include download/export links
  - [ ] Add polling for incomplete sessions

### 🎯 Stimulus Controllers (JavaScript)
- [ ] Create recorder_controller.js
  - [ ] Implement getUserMedia for audio/video recording
  - [ ] Handle MediaRecorder with proper MIME types
  - [ ] Add countdown timer and auto-stop at max duration
  - [ ] Show preview of recorded media
  - [ ] Handle form submission with recorded data
- [ ] Create player_controller.js
  - [ ] Add tick marks for filler word positions
  - [ ] Implement click-to-seek functionality
  - [ ] Sync transcript highlighting with playback
  - [ ] Handle both audio and video players
- [ ] Create transcript_controller.js
  - [ ] Highlight filler words with <mark> tags
  - [ ] Add hover effects for timeline preview
  - [ ] Handle click events for seeking

### 🔄 Background Processing
- [ ] Create Sessions::ProcessorJob
  - [ ] Set up job class with proper error handling
  - [ ] Update processing_state throughout execution
- [ ] Implement audio extraction
  - [ ] Download original_media to temporary file
  - [ ] Use streamio-ffmpeg to convert to WAV mono 16kHz
  - [ ] Calculate duration_ms from audio
  - [ ] Attach processed audio as extracted_audio
- [ ] Integrate Deepgram STT API
  - [ ] Configure API client with authentication
  - [ ] Send binary audio to Deepgram with filler_words=true
  - [ ] Parse response to extract word-level timestamps
  - [ ] Handle API errors gracefully
- [ ] Implement filler detection
  - [ ] Define English and Portuguese filler lexicons
  - [ ] Normalize text (lowercase, collapse repeated chars)
  - [ ] Match single words and phrases
  - [ ] Calculate timestamps for detected fillers
- [ ] Calculate speech metrics
  - [ ] Count total words and calculate WPM
  - [ ] Identify pauses between words (>250ms gaps)
  - [ ] Calculate average pause duration
  - [ ] Compute pause ratio and filler rate
- [ ] Persist analysis results
  - [ ] Build analysis_json with proper structure
  - [ ] Save duration_ms to model
  - [ ] Set processing_state to "done" or "failed"

### 🔍 Filler Detection System
- [ ] Define filler word lexicons
  - [ ] English: singles and phrases
  - [ ] Portuguese: singles and phrases
  - [ ] Handle stretched variants (eeeh, uhhhh)
- [ ] Implement text normalization
  - [ ] Convert to lowercase
  - [ ] Collapse repeated vowels/consonants
  - [ ] Handle punctuation and spacing
- [ ] Build phrase matching logic
  - [ ] Match multi-word filler phrases
  - [ ] Calculate phrase timestamps from constituent words
  - [ ] Avoid double-counting overlapping matches

### 🧪 Testing Suite
- [ ] Configure RSpec
  - [ ] Add rspec-rails to Gemfile
  - [ ] Run `rails generate rspec:install`
  - [ ] Configure test database
- [ ] Create model tests
  - [ ] Test Session validations
  - [ ] Test Active Storage attachments
  - [ ] Test enum states
- [ ] Create controller tests
  - [ ] Test SessionsController actions
  - [ ] Test API endpoints
  - [ ] Test file upload handling
- [ ] Create job tests
  - [ ] Test ProcessorJob with fixture files
  - [ ] Mock Deepgram API responses
  - [ ] Test filler detection with known inputs
- [ ] Create integration tests
  - [ ] Test complete upload-to-analysis flow
  - [ ] Test error handling scenarios

### 📊 API Endpoints
- [ ] Implement timeline API
  - [ ] Return duration_ms, words, fillers, metrics
  - [ ] Handle sessions without analysis
  - [ ] Add proper JSON formatting
- [ ] Implement export API
  - [ ] Generate JSON file download
  - [ ] Set proper content headers
  - [ ] Include complete analysis data
- [ ] Add audio download endpoint
  - [ ] Stream extracted_audio file
  - [ ] Set proper MIME type for WAV
  - [ ] Handle missing files gracefully

### 📝 Documentation & Final Steps
- [ ] Create comprehensive README.md
  - [ ] List prerequisites (Ruby 3.3, Node, Yarn, FFmpeg)
  - [ ] Provide setup instructions
  - [ ] Document environment variables
  - [ ] Include usage examples
- [ ] Document API endpoints
  - [ ] Describe timeline API response format
  - [ ] Document export functionality
- [ ] Create deployment notes
  - [ ] Production database recommendations
  - [ ] Active Storage service configuration
  - [ ] Environment variable requirements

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