class RepairRequestsController < ApplicationController
  # Task 5 smoke slice: a read-only queue backed by seeded data.
  # Creating, editing, assigning and resolving requests arrive in later tasks.
  def index
    @repair_requests = RepairRequest
                         .includes(:requester, :assignee, :repair_updates)
                         .newest_first
    @total_requests = @repair_requests.size
    @status_counts = RepairRequest.group(:status).count
  end
end
