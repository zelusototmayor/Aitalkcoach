import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["audioBtn", "videoBtn", "stopBtn", "status", "countdown", "preview", "videoPreview", "audioPreview", "form", "mediaKind", "fileInput"]

  connect() {
    this.mediaRecorder = null
    this.recordedChunks = []
    this.isRecording = false
    this.maxSeconds = parseInt(this.data.get("maxSeconds")) || 180
    this.countdownInterval = null
    this.timeRemaining = 0
  }

  disconnect() {
    this.stopRecording()
  }

  async startAudio() {
    await this.startRecording({ audio: true }, 'audio/webm', 'audio')
  }

  async startVideo() {
    // Try to get built-in camera first (avoid Continuity Camera on Mac)
    let videoConstraints = { width: 1280, height: 720 }
    
    try {
      const devices = await navigator.mediaDevices.enumerateDevices()
      const videoDevices = devices.filter(device => device.kind === 'videoinput')
      
      // Prefer built-in camera over external/continuity cameras
      const builtInCamera = videoDevices.find(device => 
        device.label.toLowerCase().includes('facetime') ||
        device.label.toLowerCase().includes('built-in') ||
        device.label.toLowerCase().includes('internal')
      )
      
      if (builtInCamera) {
        videoConstraints.deviceId = { exact: builtInCamera.deviceId }
      }
    } catch (error) {
      console.warn('Could not enumerate devices, using default camera:', error)
    }
    
    await this.startRecording({ 
      audio: true, 
      video: videoConstraints
    }, 'video/webm', 'video')
  }

  async startRecording(constraints, mimeType, mediaKind) {
    if (this.isRecording) return

    try {
      const stream = await navigator.mediaDevices.getUserMedia(constraints)
      
      this.mediaRecorder = new MediaRecorder(stream, { mimeType })
      this.recordedChunks = []
      this.isRecording = true
      this.timeRemaining = this.maxSeconds

      this.mediaRecorder.ondataavailable = (event) => {
        if (event.data.size > 0) {
          this.recordedChunks.push(event.data)
        }
      }

      this.mediaRecorder.onstop = () => {
        this.handleRecordingComplete(mediaKind)
        stream.getTracks().forEach(track => track.stop())
      }

      this.mediaRecorder.start()
      this.updateUI('recording')
      this.startCountdown()
      
      // Auto-stop at max duration
      setTimeout(() => {
        if (this.isRecording) {
          this.stop()
        }
      }, this.maxSeconds * 1000)

    } catch (error) {
      console.error('Error accessing media devices:', error)
      this.statusTarget.textContent = 'Error: Could not access camera/microphone'
      this.statusTarget.style.color = '#dc3545'
    }
  }

  stop() {
    if (!this.isRecording || !this.mediaRecorder) return

    this.mediaRecorder.stop()
    this.isRecording = false
    this.clearCountdown()
    this.updateUI('stopped')
  }

  handleRecordingComplete(mediaKind) {
    const blob = new Blob(this.recordedChunks, { 
      type: mediaKind === 'video' ? 'video/webm' : 'audio/webm' 
    })
    
    // Create file and set up form
    const file = new File([blob], `recording.${mediaKind === 'video' ? 'webm' : 'webm'}`, {
      type: blob.type
    })
    
    // Set media kind
    this.mediaKindTarget.value = mediaKind
    
    // Create a DataTransfer to set the file input
    const dataTransfer = new DataTransfer()
    dataTransfer.items.add(file)
    this.fileInputTarget.files = dataTransfer.files
    
    // Show preview
    this.showPreview(blob, mediaKind)
  }

  showPreview(blob, mediaKind) {
    const url = URL.createObjectURL(blob)
    
    if (mediaKind === 'video') {
      this.videoPreviewTarget.src = url
      this.videoPreviewTarget.style.display = 'block'
      this.audioPreviewTarget.style.display = 'none'
    } else {
      this.audioPreviewTarget.src = url
      this.audioPreviewTarget.style.display = 'block'
      this.videoPreviewTarget.style.display = 'none'
    }
    
    this.previewTarget.style.display = 'block'
    this.statusTarget.textContent = 'Recording complete! Review and submit below.'
    this.statusTarget.style.color = '#28a745'
  }

  updateUI(state) {
    switch(state) {
      case 'recording':
        this.audioBtnTarget.disabled = true
        this.videoBtnTarget.disabled = true
        this.stopBtnTarget.style.display = 'inline-block'
        this.statusTarget.textContent = 'Recording... Click stop when finished'
        this.statusTarget.style.color = '#dc3545'
        break
      case 'stopped':
        this.audioBtnTarget.disabled = false
        this.videoBtnTarget.disabled = false
        this.stopBtnTarget.style.display = 'none'
        this.countdownTarget.textContent = ''
        break
    }
  }

  startCountdown() {
    this.countdownInterval = setInterval(() => {
      this.timeRemaining--
      
      const minutes = Math.floor(this.timeRemaining / 60)
      const seconds = this.timeRemaining % 60
      
      this.countdownTarget.textContent = 
        `Time remaining: ${minutes}:${seconds.toString().padStart(2, '0')}`
      
      if (this.timeRemaining <= 0) {
        this.clearCountdown()
      }
    }, 1000)
  }

  clearCountdown() {
    if (this.countdownInterval) {
      clearInterval(this.countdownInterval)
      this.countdownInterval = null
    }
  }
}