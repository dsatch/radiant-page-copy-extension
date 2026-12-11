# Mirrors the pages, page_parts and page_fields tables in Radiant 8's schema,
# plus a position column (radiant/radiant#471) and two test-only tables.
class CreateRadiantTables < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string :name
    end

    create_table :pages do |t|
      t.string   :title
      t.string   :slug, limit: 100
      t.string   :breadcrumb, limit: 160
      t.string   :class_name, limit: 25
      t.integer  :status_id, default: 1, null: false
      t.integer  :parent_id
      t.integer  :layout_id
      t.integer  :position
      t.boolean  :virtual, default: false, null: false
      t.integer  :lock_version, default: 0
      t.text     :allowed_children_cache
      t.datetime :published_at
      t.integer  :created_by_id
      t.integer  :updated_by_id
      t.timestamps null: true
      t.index [ :slug, :parent_id ]
      t.index :parent_id
    end

    create_table :page_parts do |t|
      t.string  :name, limit: 100
      t.string  :filter_id, limit: 25
      t.text    :content
      t.integer :page_id
      t.index [ :page_id, :name ]
    end

    create_table :page_fields do |t|
      t.string  :name
      t.string  :content
      t.integer :page_id
      t.index [ :page_id, :name, :content ]
    end

    create_table :page_attachments do |t|
      t.string  :name
      t.integer :page_id
    end
  end
end
