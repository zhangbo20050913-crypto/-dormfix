# Small offset paginator for the HTML collection routes. Keeps invalid or
# out-of-range page values safe and always exposes a 1-based page number.
class Paginator
  DEFAULT_PER_PAGE = 5

  attr_reader :page, :per_page, :total_count, :total_pages

  def initialize(scope, page: 1, per_page: DEFAULT_PER_PAGE)
    @scope = scope
    @per_page = per_page
    @total_count = scope.count
    @total_pages = [ (@total_count / @per_page.to_f).ceil, 1 ].max

    @page = [ normalize_page(page), @total_pages ].min
  end

  def records
    @scope.limit(@per_page).offset((@page - 1) * @per_page)
  end

  def previous_page
    page > 1 ? page - 1 : nil
  end

  def next_page
    page < total_pages ? page + 1 : nil
  end

  def first_item
    total_count.zero? ? 0 : ((page - 1) * per_page) + 1
  end

  def last_item
    [ page * per_page, total_count ].min
  end

  private

  def normalize_page(value)
    return 1 unless value.is_a?(String) || value.is_a?(Integer)

    requested_page = value.to_i
    requested_page < 1 ? 1 : requested_page
  end
end
