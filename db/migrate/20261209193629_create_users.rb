class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email_address, null: false
      t.string :password_digest, null: false
      # The name players see in every game; unique whatever the case.
      t.string :username, null: false, collation: "NOCASE"
      t.string :locale, null: false, default: "en"
      t.datetime :confirmed_at

      t.timestamps
    end
    add_index :users, :email_address, unique: true
    add_index :users, :username, unique: true
  end
end
