import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["content"]

  connect() {
    this.sessionId = this.data.get("sessionId")
    this.words = []
    this.fillers = []
    
    this.loadTranscriptData()
  }

  async loadTranscriptData() {
    try {
      const response = await fetch(`/api/sessions/${this.sessionId}/timeline`)
      const data = await response.json()
      
      this.words = data.words || []
      this.fillers = data.fillers || []
      
      this.renderTranscript()
    } catch (error) {
      console.error('Failed to load transcript data:', error)
      this.contentTarget.textContent = 'Failed to load transcript'
    }
  }

  renderTranscript() {
    if (this.words.length === 0) {
      this.contentTarget.textContent = 'No transcript available'
      return
    }

    // Create a map of filler positions for quick lookup
    const fillerMap = new Map()
    this.fillers.forEach(filler => {
      const key = `${filler.start_ms}-${filler.end_ms}`
      fillerMap.set(key, filler)
    })

    let html = ''
    
    this.words.forEach((word, index) => {
      const wordStart = word.start_ms
      const wordEnd = word.end_ms
      
      // Check if this word is part of a filler
      let isFiller = false
      for (const [key, filler] of fillerMap) {
        if (wordStart >= filler.start_ms && wordEnd <= filler.end_ms) {
          isFiller = true
          break
        }
      }
      
      const wordElement = isFiller 
        ? `<mark class="filler-word" data-start="${wordStart}" data-end="${wordEnd}">${word.t}</mark>`
        : `<span class="word" data-start="${wordStart}" data-end="${wordEnd}">${word.t}</span>`
      
      html += wordElement + ' '
      
      // Add line break occasionally for readability
      if (index > 0 && index % 20 === 0) {
        html += '<br>'
      }
    })
    
    this.contentTarget.innerHTML = html

    // Add click-to-seek functionality
    this.contentTarget.querySelectorAll('.word, .filler-word').forEach(element => {
      element.style.cursor = 'pointer'
      element.addEventListener('click', () => {
        const startTime = parseInt(element.dataset.start) / 1000
        this.seekToTime(startTime)
      })
    })
  }

  highlightAtTime(currentTimeSeconds) {
    const currentTimeMs = currentTimeSeconds * 1000
    
    // Remove existing highlight
    this.contentTarget.querySelectorAll('.current-word').forEach(el => {
      el.classList.remove('current-word')
    })
    
    // Find and highlight current word
    this.contentTarget.querySelectorAll('.word, .filler-word').forEach(element => {
      const startMs = parseInt(element.dataset.start)
      const endMs = parseInt(element.dataset.end)
      
      if (currentTimeMs >= startMs && currentTimeMs <= endMs) {
        element.classList.add('current-word')
        
        // Scroll into view if needed
        if (!this.isElementInViewport(element)) {
          element.scrollIntoView({ behavior: 'smooth', block: 'center' })
        }
      }
    })
  }

  isElementInViewport(element) {
    const rect = element.getBoundingClientRect()
    const containerRect = this.contentTarget.getBoundingClientRect()
    
    return (
      rect.top >= containerRect.top &&
      rect.bottom <= containerRect.bottom
    )
  }

  seekToTime(timeSeconds) {
    // Find the player controller and trigger seek
    const playerController = this.application.getControllerForElementAndIdentifier(
      document.querySelector('[data-controller~="player"]'), 'player'
    )
    
    if (playerController) {
      playerController.seekTo({ params: { time: timeSeconds } })
    }
  }
}

// Add CSS for transcript styling
const style = document.createElement('style')
style.textContent = `
  .transcript .word, .transcript .filler-word {
    padding: 2px 1px;
    border-radius: 2px;
    transition: background-color 0.2s;
  }
  
  .transcript .word:hover, .transcript .filler-word:hover {
    background-color: #e9ecef;
  }
  
  .transcript .current-word {
    background-color: #007bff !important;
    color: white !important;
  }
  
  .transcript .filler-word {
    background-color: #ffeb3b;
    font-weight: 600;
  }
`
document.head.appendChild(style)