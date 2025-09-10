class CreateSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :sessions do |t|
      t.string :title
      t.string :media_kind
      t.string :language, default: "en"
      t.integer :duration_ms
      t.text :analysis_json
      t.string :processing_state, default: "queued"
      t.text :error_text

      t.timestamps
    end

    add_index :sessions, :processing_state
    add_index :sessions, :created_at
  end
end
