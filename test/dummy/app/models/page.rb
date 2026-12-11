# A cut-down copy of Radiant 8's Page model (rails8 branch): the same columns,
# validations, status callback and single-table inheritance on class_name.
# The position column stands in for the manual ordering proposed in
# radiant/radiant#471, which reorder_children also adds.
class Page < ApplicationRecord
  include RadiantPageCopy::Copyable

  self.inheritance_column = :class_name

  belongs_to :parent, class_name: "Page", optional: true
  has_many :children, -> { order(virtual: :desc, title: :asc) }, class_name: "Page", foreign_key: :parent_id, dependent: :destroy
  has_many :parts, -> { order(:id) }, class_name: "PagePart", dependent: :destroy
  has_many :fields, -> { order(:id) }, class_name: "PageField", dependent: :destroy
  has_many :attachments, class_name: "PageAttachment", dependent: :destroy

  before_save :update_status

  validates_presence_of :title, :slug, :breadcrumb, :status_id
  validates_length_of :title, maximum: 255
  validates_length_of :slug, maximum: 100
  validates_length_of :breadcrumb, maximum: 160
  validates_format_of :slug, with: %r{\A([-_.A-Za-z0-9]*|/)\z}
  validates_uniqueness_of :slug, scope: :parent_id

  def published? = status_id == Status::PUBLISHED
  def scheduled? = status_id == Status::SCHEDULED

  def update_status
    self.published_at = Time.zone.now if published? && published_at.nil?

    if published_at && (published? || scheduled?)
      self.status_id = published_at > Time.zone.now ? Status::SCHEDULED : Status::PUBLISHED
    end
  end
end
