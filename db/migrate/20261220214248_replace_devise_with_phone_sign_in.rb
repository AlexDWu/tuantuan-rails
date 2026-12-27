# frozen_string_literal: true

# Swaps Devise's email/password users for phone sign-in (ADR 0001).
# There is no production data, so existing users and everything they own are
# deleted and recreated rather than migrated.
class ReplaceDeviseWithPhoneSignIn < ActiveRecord::Migration[8.1]
  DEVISE_COLUMNS = %i[
    email encrypted_password reset_password_token reset_password_sent_at remember_created_at
    sign_in_count current_sign_in_at last_sign_in_at current_sign_in_ip last_sign_in_ip
    confirmation_token confirmed_at confirmation_sent_at unconfirmed_email
    failed_attempts unlock_token locked_at
  ].freeze

  def up
    %w[item_orders orders items hauls users].each { |table| execute "DELETE FROM #{table}" }

    remove_index :users, :email
    remove_index :users, :reset_password_token
    remove_index :users, :confirmation_token
    remove_index :users, :unlock_token
    remove_columns :users, *DEVISE_COLUMNS
    add_column :users, :phone, :string, null: false # rubocop:disable Rails/NotNullColumn -- the table is empty
    add_column :users, :name, :string
    add_index :users, :phone, unique: true

    create_table :identities do |t|
      t.references :user, null: false, foreign_key: true
      t.string :provider, null: false
      t.string :uid, null: false
      t.timestamps
      t.index %i[provider uid], unique: true
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
