import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["mediaElement", "timeline"]

  connect() {
    this.sessionId = this.data.get("sessionId")
    this.fillers = []
    this.words = []
    this.duration = 0
    
    this.loadTimelineData()
    this.setupMediaEvents()
  }

  async loadTimelineData() {
    try {
      const response = await fetch(`/api/sessions/${this.sessionId}/timeline`)
      const data = await response.json()
      
      this.fillers = data.fillers || []
      this.words = data.words || []
      this.duration = data.duration_ms || 0
      
      this.renderTimeline()
    } catch (error) {
      console.error('Failed to load timeline data:', error)
    }
  }

  setupMediaEvents() {
    this.mediaElementTarget.addEventListener('loadedmetadata', () => {
      this.renderTimeline()
    })

    this.mediaElementTarget.addEventListener('timeupdate', () => {
      this.updateTranscriptHighlight()
    })

    // Click timeline to seek
    this.timelineTarget.addEventListener('click', (event) => {
      const rect = this.timelineTarget.getBoundingClientRect()
      const clickX = event.clientX - rect.left
      const percentage = clickX / rect.width
      const newTime = (this.duration / 1000) * percentage
      
      this.mediaElementTarget.currentTime = newTime
    })
  }

  renderTimeline() {
    if (!this.timelineTarget || this.duration === 0) return

    // Clear existing markers
    this.timelineTarget.innerHTML = ''

    // Add filler markers
    this.fillers.forEach(filler => {
      const marker = document.createElement('div')
      marker.className = 'filler-marker'
      marker.style.position = 'absolute'
      marker.style.left = `${(filler.start_ms / this.duration) * 100}%`
      marker.style.width = '3px'
      marker.style.height = '100%'
      marker.style.backgroundColor = '#ff6b6b'
      marker.style.cursor = 'pointer'
      marker.title = `${filler.term} at ${this.formatTime(filler.start_ms / 1000)}`
      
      marker.addEventListener('click', (event) => {
        event.stopPropagation()
        this.seekTo({ params: { time: filler.start_ms / 1000 } })
      })
      
      this.timelineTarget.appendChild(marker)
    })

    // Add progress indicator
    const progressBar = document.createElement('div')
    progressBar.className = 'progress-bar'
    progressBar.style.position = 'absolute'
    progressBar.style.top = '0'
    progressBar.style.height = '100%'
    progressBar.style.backgroundColor = '#007bff'
    progressBar.style.width = '0%'
    progressBar.style.pointerEvents = 'none'
    progressBar.style.zIndex = '1'
    
    this.timelineTarget.appendChild(progressBar)
    this.progressBar = progressBar
  }

  updateTranscriptHighlight() {
    if (!this.progressBar) return

    const currentTime = this.mediaElementTarget.currentTime
    const progress = (currentTime / (this.duration / 1000)) * 100
    
    this.progressBar.style.width = `${Math.min(progress, 100)}%`

    // Update transcript highlighting if transcript controller exists
    const transcriptController = this.application.getControllerForElementAndIdentifier(
      document.querySelector('[data-controller~="transcript"]'), 'transcript'
    )
    
    if (transcriptController) {
      transcriptController.highlightAtTime(currentTime)
    }
  }

  seekTo(event) {
    const time = event.params.time
    this.mediaElementTarget.currentTime = time
  }

  formatTime(seconds) {
    const minutes = Math.floor(seconds / 60)
    const secs = Math.floor(seconds % 60)
    return `${minutes}:${secs.toString().padStart(2, '0')}`
  }
}