class RepairUpdatesController < ApplicationController
  before_action :set_repair_update, only: %i[show edit update destroy]
  before_action :set_form_options, only: %i[new create edit update]

  # GET /repair_updates
  # Frame: repair_updates_list. Query: author_id (filter), sort, page.
  def index
    load_index
  end

  # GET /repair_updates/:id
  def show
  end

  # GET /repair_updates/new
  def new
    @repair_update = RepairUpdate.new
    preselect_repair_request
  end

  # POST /repair_updates
  def create
    @repair_update = RepairUpdate.new(repair_update_params)

    if @repair_update.save
      redirect_to repair_request_path(@repair_update.repair_request_id, anchor: "repair_updates"),
                  notice: "Repair note was added."
    else
      render :new, status: :unprocessable_entity, formats: [ :html ]
    end
  end

  # GET /repair_updates/:id/edit
  def edit
  end

  # PATCH/PUT /repair_updates/:id
  def update
    if @repair_update.update(repair_update_params)
      redirect_to repair_request_path(@repair_update.repair_request_id, anchor: "repair_updates"),
                  notice: "Repair note was updated."
    else
      render :edit, status: :unprocessable_entity, formats: [ :html ]
    end
  end

  # DELETE /repair_updates/:id
  # HTML requests redirect (302). A Turbo Stream request with stream=list
  # refreshes the notes frame and flash in place.
  def destroy
    parent_request_id = @repair_update.repair_request_id
    @repair_update.destroy!
    notice = "Repair note was deleted."

    respond_to do |format|
      format.html do
        redirect_to repair_request_path(parent_request_id, anchor: "repair_updates"), notice: notice
      end

      format.turbo_stream do
        if params[:stream] == "list"
          load_index
          flash.now[:notice] = notice
        else
          redirect_to repair_request_path(parent_request_id, anchor: "repair_updates"), notice: notice
        end
      end
    end
  end

  private

  def set_repair_update
    @repair_update = RepairUpdate.includes(:repair_request, :author).find(params[:id])
    @parent_request = @repair_update.repair_request
  end

  def set_form_options
    @authors = User.staff.order(:name)
    @repair_requests = RepairRequest.order(created_at: :desc, id: :desc)
  end

  def repair_update_params
    params.require(:repair_update).permit(:repair_request_id, :author_id, :body)
  end

  def preselect_repair_request
    raw_id = params[:repair_request_id]
    return unless raw_id.is_a?(String) || raw_id.is_a?(Integer)

    request = RepairRequest.find_by(id: raw_id)
    @repair_update.repair_request_id = request.id if request
  end

  def load_index
    @authors = User.staff.order(:name)
    @author = find_filter_author(params[:author_id])
    @author_id = @author&.id
    @sort = params[:sort].to_s == "oldest" ? "oldest" : "newest"

    scope = RepairUpdate.includes(:repair_request, :author)
    scope = scope.where(author_id: @author_id) if @author
    direction = @sort == "oldest" ? :asc : :desc
    scope = scope.order(created_at: direction, id: direction)

    @page = Paginator.new(scope, page: params[:page])
    @repair_updates = @page.records
  end

  def find_filter_author(value)
    return unless value.is_a?(String) || value.is_a?(Integer)

    User.staff.find_by(id: value)
  end
end
