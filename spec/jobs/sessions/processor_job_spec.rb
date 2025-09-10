require 'rails_helper'

RSpec.describe Sessions::ProcessorJob, type: :job do
  let(:session) do
    session = Session.new(title: 'Test Session', language: 'en')
    session.original_media.attach(
      io: StringIO.new('fake audio data'),
      filename: 'test.wav',
      content_type: 'audio/wav'
    )
    session.save!
    session
  end

  describe '#perform' do
    it 'sets processing state to processing' do
      # Mock the processing methods to avoid external dependencies
      allow_any_instance_of(Sessions::ProcessorJob).to receive(:extract_audio)
      allow_any_instance_of(Sessions::ProcessorJob).to receive(:transcribe_with_deepgram)
      allow_any_instance_of(Sessions::ProcessorJob).to receive(:detect_fillers)
      allow_any_instance_of(Sessions::ProcessorJob).to receive(:calculate_metrics)
      
      Sessions::ProcessorJob.perform_now(session.id)
      
      session.reload
      expect(session.processing_state).to eq('done')
    end

    it 'handles errors and sets failed state' do
      allow_any_instance_of(Sessions::ProcessorJob).to receive(:extract_audio)
        .and_raise(StandardError.new('Test error'))
      
      expect {
        Sessions::ProcessorJob.perform_now(session.id)
      }.to raise_error(StandardError)
      
      session.reload
      expect(session.processing_state).to eq('failed')
      expect(session.error_text).to include('Test error')
    end
  end

  describe 'filler detection' do
    let(:job) { Sessions::ProcessorJob.new }

    describe '#normalize_word' do
      it 'normalizes words correctly' do
        expect(job.send(:normalize_word, 'HELLO')).to eq('hello')
        expect(job.send(:normalize_word, 'uhhhh')).to eq('uh')
        expect(job.send(:normalize_word, 'éééé')).to eq('é')
        expect(job.send(:normalize_word, 'test!!!')).to eq('test')
      end
    end

    describe 'FILLERS constant' do
      it 'defines English fillers' do
        expect(Sessions::ProcessorJob::FILLERS['en'][:singles]).to include('um', 'uh', 'like')
        expect(Sessions::ProcessorJob::FILLERS['en'][:phrases]).to include('you know', 'i mean')
      end

      it 'defines Portuguese fillers' do
        expect(Sessions::ProcessorJob::FILLERS['pt'][:singles]).to include('é', 'tipo', 'pois')
        expect(Sessions::ProcessorJob::FILLERS['pt'][:phrases]).to include('tá bem', 'tipo assim')
      end
    end
  end
end