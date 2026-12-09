# frozen_string_literal: true

# Query encapsulation. `filter(options)` applies `filter_by_<key>` for every
# present option the subclass defines, then ordering and limit/offset paging.
class ApplicationRepository
  DEFAULT_LIMIT = 20
  MAX_LIMIT = 100
  # Well inside PostgreSQL's bigint OFFSET; deeper pages are empty anyway.
  MAX_OFFSET = 1_000_000

  def initialize(scope = default_scope)
    @scope = scope
  end

  def default_scope
    raise NotImplementedError
  end

  def filter(options = {})
    @options = options.to_h.symbolize_keys
    @options.each do |key, value|
      method_name = "filter_by_#{key}"
      next if value.nil? || !respond_to?(method_name, true)

      @scope = send(method_name, value) || @scope
    end
    self
  end

  # @return [Array(Array<ActiveRecord::Base>, Hash)] the page and its pagination metadata
  def paginate
    limit = (@options[:limit] || DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)
    offset = @options[:offset].to_i.clamp(0, MAX_OFFSET)
    records = ordered.limit(limit + 1).offset(offset).to_a
    has_next = records.size > limit

    [records.first(limit), pagination(limit, offset, has_next)]
  end

  delegate :to_a, to: :ordered

  private def ordered
    @scope.order(sort_order)
  end

  private def sort_order
    { id: :desc }
  end

  private def pagination(limit, offset, has_next)
    {
      limit: limit,
      offset: offset,
      next_offset: has_next ? offset + limit : nil,
      prev_offset: offset.positive? ? [offset - limit, 0].max : nil,
    }
  end
end
