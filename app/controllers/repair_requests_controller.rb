class RepairRequestsController < ApplicationController
  before_action :set_repair_request, only: %i[show edit update destroy]
  before_action :set_form_options, only: %i[new create edit update]

  # GET /repair_requests
  # Frame: repair_requests_list. Query: status (filter), sort, page.
  def index
    load_index
  end

  # GET /repair_requests/:id
  def show
    @repair_updates = @repair_request.repair_updates.includes(:author).chronological
  end

  # GET /repair_requests/new
  def new
    @repair_request = RepairRequest.new
  end

  # POST /repair_requests
  def create
    @repair_request = RepairRequest.new(repair_request_params)

    if @repair_request.save
      redirect_to repair_request_path(@repair_request), notice: "Repair request was created."
    else
      render :new, status: :unprocessable_entity, formats: [ :html ]
    end
  end

  # GET /repair_requests/:id/edit
  def edit
  end

  # PATCH/PUT /repair_requests/:id
  def update
    if @repair_request.update(repair_request_params)
      redirect_to repair_request_path(@repair_request), notice: "Repair request was updated."
    else
      render :edit, status: :unprocessable_entity, formats: [ :html ]
    end
  end

  # DELETE /repair_requests/:id
  # HTML requests redirect (302). A Turbo Stream request with stream=list
  # refreshes the queue frame and summary counters in place.
  def destroy
    @repair_request.destroy!
    notice = "Repair request was deleted."

    respond_to do |format|
      format.html { redirect_to repair_requests_path, notice: notice }

      format.turbo_stream do
        if params[:stream] == "list"
          load_index
          flash.now[:notice] = notice
        else
          redirect_to repair_requests_path, notice: notice
        end
      end
    end
  end

  private

  def set_repair_request
    @repair_request = RepairRequest.includes(:requester, :assignee).find(params[:id])
  end

  def set_form_options
    @requesters = User.student.order(:name)
    @assignees = User.staff.order(:name)
  end

  def repair_request_params
    params.require(:repair_request).permit(
      :title, :room, :category, :description, :priority, :status,
      :requester_id, :assignee_id
    )
  end

  def load_index
    @status = RepairRequest.statuses.key?(params[:status].to_s) ? params[:status].to_s : nil
    @priority = RepairRequest.priorities.key?(params[:priority].to_s) ? params[:priority].to_s : nil
    @sort = params[:sort].to_s == "oldest" ? "oldest" : "newest"

    scope = RepairRequest.includes(:requester, :assignee, :repair_updates)
    scope = scope.where(status: @status) if @status
    scope = scope.where(priority: @priority) if @priority
    sort_direction = @sort == "oldest" ? :asc : :desc
    scope = scope.order(created_at: sort_direction, id: sort_direction)

    @page = Paginator.new(scope, page: params[:page])
    @repair_requests = @page.records
    load_stats
  end

  def load_stats
    @total_requests = RepairRequest.count
    @status_counts = RepairRequest.group(:status).count
  end
end
