class PagePart < ApplicationRecord
  default_scope { order(:name) }
  belongs_to :page
  validates_presence_of :name
  validates_length_of :name, maximum: 100
  validates_length_of :filter_id, maximum: 25, allow_nil: true

  # Radiant sets new parts to the site's default filter.
  after_initialize { self.filter_id ||= "Markdown" if new_record? }
end
