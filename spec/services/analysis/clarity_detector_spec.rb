require 'rails_helper'

RSpec.describe Analysis::ClarityDetector do
  describe '#analyze' do
    context 'with English transcript' do
      let(:detector) { described_class.new('en') }
      let(:english_words) do
        [
          { t: "um", start_ms: 0, end_ms: 500, conf: 0.9 },
          { t: "i", start_ms: 600, end_ms: 700, conf: 0.95 },
          { t: "think", start_ms: 800, end_ms: 1100, conf: 0.9 },
          { t: "the", start_ms: 1200, end_ms: 1300, conf: 0.95 },
          { t: "reason", start_ms: 1400, end_ms: 1700, conf: 0.92 },
          { t: "why", start_ms: 1800, end_ms: 1950, conf: 0.88 },
          { t: "is", start_ms: 2000, end_ms: 2100, conf: 0.95 },
          { t: "because", start_ms: 2200, end_ms: 2600, conf: 0.9 },
          { t: "you", start_ms: 2700, end_ms: 2850, conf: 0.93 },
          { t: "know", start_ms: 2900, end_ms: 3100, conf: 0.91 },
          { t: "we", start_ms: 3200, end_ms: 3300, conf: 0.95 },
          { t: "have", start_ms: 3400, end_ms: 3600, conf: 0.94 },
          { t: "like", start_ms: 3700, end_ms: 3900, conf: 0.89 },
          { t: "a", start_ms: 4000, end_ms: 4050, conf: 0.96 },
          { t: "bunch", start_ms: 4100, end_ms: 4400, conf: 0.87 },
          { t: "of", start_ms: 4500, end_ms: 4600, conf: 0.95 },
          { t: "issues", start_ms: 4700, end_ms: 5100, conf: 0.92 },
          { t: "and", start_ms: 5200, end_ms: 5350, conf: 0.94 },
          { t: "stuff", start_ms: 5400, end_ms: 5700, conf: 0.88 },
          { t: "and", start_ms: 5800, end_ms: 5950, conf: 0.93 },
          { t: "then", start_ms: 6000, end_ms: 6250, conf: 0.9 },
          { t: "so", start_ms: 6300, end_ms: 6450, conf: 0.92 },
          { t: "basically", start_ms: 6500, end_ms: 7000, conf: 0.86 },
          { t: "what", start_ms: 7100, end_ms: 7250, conf: 0.94 },
          { t: "happened", start_ms: 7300, end_ms: 7700, conf: 0.91 },
          { t: "was", start_ms: 7800, end_ms: 7950, conf: 0.95 },
          { t: "that", start_ms: 8000, end_ms: 8150, conf: 0.93 },
          { t: "we", start_ms: 8200, end_ms: 8300, conf: 0.96 },
          { t: "had", start_ms: 8400, end_ms: 8550, conf: 0.94 }
        ]
      end

      it 'detects hedge words' do
        result = detector.analyze(english_words)
        
        hedge_issues = result[:issues].select { |issue| issue[:type] == 'hedge' }
        expect(hedge_issues).not_to be_empty
        
        # Should find "i think"
        i_think_issue = hedge_issues.find { |issue| issue[:term] == 'i think' }
        expect(i_think_issue).not_to be_nil
        expect(i_think_issue[:start_ms]).to eq(600)
        expect(i_think_issue[:description]).to eq('Hedge word: "i think"')
      end

      it 'detects pleonasms' do
        result = detector.analyze(english_words)
        
        pleonasm_issues = result[:issues].select { |issue| issue[:type] == 'pleonasm' }
        expect(pleonasm_issues).not_to be_empty
        
        # Should find "reason why is because"
        pleonasm_issue = pleonasm_issues.find { |issue| issue[:term] == 'reason why is because' }
        expect(pleonasm_issue).not_to be_nil
        expect(pleonasm_issue[:start_ms]).to eq(1400)
        expect(pleonasm_issue[:description]).to eq('Redundant expression: "reason why is because"')
      end

      it 'detects vague quantifiers' do
        result = detector.analyze(english_words)
        
        vagueness_issues = result[:issues].select { |issue| issue[:type] == 'vagueness' }
        expect(vagueness_issues).not_to be_empty
        
        # Should find "a bunch of" and "and stuff"
        bunch_issue = vagueness_issues.find { |issue| issue[:term] == 'a bunch of' }
        expect(bunch_issue).not_to be_nil
        
        stuff_issue = vagueness_issues.find { |issue| issue[:term] == 'and stuff' }
        expect(stuff_issue).not_to be_nil
      end

      it 'detects run-on patterns' do
        result = detector.analyze(english_words)
        
        run_on_issues = result[:issues].select { |issue| issue[:type] == 'run_on' }
        # May or may not find run-on issues depending on conjunction density
        
        expect(result[:scores]).to have_key(:run_on)
        expect(result[:scores][:run_on]).to be_a(Float)
      end

      it 'calculates clarity scores' do
        result = detector.analyze(english_words)
        
        expect(result[:scores][:clarity]).to be_a(Float)
        expect(result[:scores][:clarity]).to be_between(0.0, 1.0)
        
        expect(result[:scores][:hedge]).to be_a(Float)
        expect(result[:scores][:redundancy]).to be_a(Float)
        expect(result[:scores][:vagueness]).to be_a(Float)
        expect(result[:scores][:content_ratio]).to be_a(Float)
      end

      it 'provides issue counts' do
        result = detector.analyze(english_words)
        
        expect(result[:counts][:total_issues]).to be > 0
        expect(result[:counts][:hedges]).to be >= 0
        expect(result[:counts][:pleonasms]).to be >= 0
        expect(result[:counts][:vagueness]).to be >= 0
      end

      it 'sorts issues by start time' do
        result = detector.analyze(english_words)
        
        start_times = result[:issues].map { |issue| issue[:start_ms] }
        expect(start_times).to eq(start_times.sort)
      end
    end

    context 'with Portuguese transcript' do
      let(:detector) { described_class.new('pt') }
      let(:portuguese_words) do
        [
          { t: "eh", start_ms: 0, end_ms: 400, conf: 0.85 },
          { t: "eu", start_ms: 500, end_ms: 650, conf: 0.94 },
          { t: "acho", start_ms: 700, end_ms: 1000, conf: 0.91 },
          { t: "que", start_ms: 1100, end_ms: 1250, conf: 0.96 },
          { t: "a", start_ms: 1300, end_ms: 1350, conf: 0.97 },
          { t: "razão", start_ms: 1400, end_ms: 1700, conf: 0.89 },
          { t: "é", start_ms: 1800, end_ms: 1900, conf: 0.95 },
          { t: "porque", start_ms: 2000, end_ms: 2400, conf: 0.92 },
          { t: "sabe", start_ms: 2500, end_ms: 2750, conf: 0.88 },
          { t: "temos", start_ms: 2800, end_ms: 3100, conf: 0.93 },
          { t: "tipo", start_ms: 3200, end_ms: 3500, conf: 0.87 },
          { t: "montes", start_ms: 3600, end_ms: 3950, conf: 0.84 },
          { t: "de", start_ms: 4000, end_ms: 4100, conf: 0.96 },
          { t: "problemas", start_ms: 4200, end_ms: 4700, conf: 0.91 },
          { t: "e", start_ms: 4800, end_ms: 4900, conf: 0.95 },
          { t: "tal", start_ms: 5000, end_ms: 5200, conf: 0.89 },
          { t: "então", start_ms: 5300, end_ms: 5650, conf: 0.92 },
          { t: "basicamente", start_ms: 5700, end_ms: 6300, conf: 0.86 },
          { t: "o", start_ms: 6400, end_ms: 6450, conf: 0.97 },
          { t: "que", start_ms: 6500, end_ms: 6650, conf: 0.94 },
          { t: "aconteceu", start_ms: 6700, end_ms: 7200, conf: 0.89 },
          { t: "foi", start_ms: 7300, end_ms: 7500, conf: 0.93 }
        ]
      end

      it 'detects Portuguese hedge words' do
        result = detector.analyze(portuguese_words)
        
        hedge_issues = result[:issues].select { |issue| issue[:type] == 'hedge' }
        expect(hedge_issues).not_to be_empty
        
        # Should find "eu acho"
        eu_acho_issue = hedge_issues.find { |issue| issue[:term] == 'eu acho' }
        expect(eu_acho_issue).not_to be_nil
        expect(eu_acho_issue[:start_ms]).to eq(500)
      end

      it 'detects Portuguese pleonasms' do
        result = detector.analyze(portuguese_words)
        
        pleonasm_issues = result[:issues].select { |issue| issue[:type] == 'pleonasm' }
        expect(pleonasm_issues).not_to be_empty
        
        # Should find "a razão é porque"
        razao_issue = pleonasm_issues.find { |issue| issue[:term] == 'a razão é porque' }
        expect(razao_issue).not_to be_nil
        expect(razao_issue[:start_ms]).to eq(1300)
      end

      it 'detects Portuguese vague quantifiers' do
        result = detector.analyze(portuguese_words)
        
        vagueness_issues = result[:issues].select { |issue| issue[:type] == 'vagueness' }
        expect(vagueness_issues).not_to be_empty
        
        # Should find "montes de" and "e tal"
        montes_issue = vagueness_issues.find { |issue| issue[:term] == 'montes de' }
        expect(montes_issue).not_to be_nil
        
        e_tal_issue = vagueness_issues.find { |issue| issue[:term] == 'e tal' }
        expect(e_tal_issue).not_to be_nil
      end

      it 'calculates clarity scores for Portuguese' do
        result = detector.analyze(portuguese_words)
        
        expect(result[:scores][:clarity]).to be_a(Float)
        expect(result[:scores][:clarity]).to be_between(0.0, 1.0)
        
        expect(result[:counts][:total_issues]).to be > 0
      end
    end

    context 'with empty input' do
      let(:detector) { described_class.new('en') }

      it 'returns empty result for empty words array' do
        result = detector.analyze([])
        
        expect(result[:issues]).to be_empty
        expect(result[:scores][:clarity]).to eq(1.0)
        expect(result[:counts][:total_issues]).to eq(0)
      end

      it 'returns empty result for nil input' do
        result = detector.analyze(nil)
        
        expect(result[:issues]).to be_empty
        expect(result[:scores][:clarity]).to eq(1.0)
        expect(result[:counts][:total_issues]).to eq(0)
      end
    end

    context 'with false start detection' do
      let(:detector) { described_class.new('en') }
      let(:false_start_words) do
        [
          { t: "the", start_ms: 0, end_ms: 200, conf: 0.95 },
          { t: "problem", start_ms: 250, end_ms: 600, conf: 0.92 },
          { t: "is", start_ms: 650, end_ms: 750, conf: 0.94 },
          { t: "that", start_ms: 800, end_ms: 950, conf: 0.91 },
          { t: "the", start_ms: 1000, end_ms: 1150, conf: 0.93 },
          { t: "problem", start_ms: 1200, end_ms: 1500, conf: 0.89 },
          { t: "is", start_ms: 1550, end_ms: 1650, conf: 0.95 }
        ]
      end

      it 'detects false starts (repeated phrases)' do
        result = detector.analyze(false_start_words)
        
        false_start_issues = result[:issues].select { |issue| issue[:type] == 'false_start' }
        expect(false_start_issues).not_to be_empty
        
        # Should find repeated "the problem" or "problem is"
        repeated_issue = false_start_issues.first
        expect(repeated_issue[:description]).to include("Repeated phrase:")
        expect(repeated_issue[:start_ms]).to be >= 0
        expect(repeated_issue[:end_ms]).to be > repeated_issue[:start_ms]
      end
    end

    context 'with unsupported language' do
      let(:detector) { described_class.new('unsupported') }
      let(:words) do
        [
          { t: "hello", start_ms: 0, end_ms: 500, conf: 0.9 },
          { t: "world", start_ms: 600, end_ms: 1000, conf: 0.95 }
        ]
      end

      it 'uses default empty rules and returns reasonable results' do
        result = detector.analyze(words)
        
        expect(result[:scores][:clarity]).to eq(1.0) # No rules means perfect score
        expect(result[:issues]).to be_empty
        expect(result[:counts][:total_issues]).to eq(0)
      end
    end
  end
end