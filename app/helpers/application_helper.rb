module ApplicationHelper
  def field_error_id(record, attribute)
    "#{record.model_name.param_key}_#{attribute}_error"
  end

  def field_error(record, attribute)
    messages = record.errors.full_messages_for(attribute)
    return if messages.empty?

    content_tag(:p, messages.to_sentence, class: "field-error", id: field_error_id(record, attribute),
                data: { server_error: true })
  end

  def field_aria(record, attribute)
    return {} unless record.errors[attribute].any?

    { aria: { invalid: true, describedby: field_error_id(record, attribute) } }
  end

  def nav_active?(path)
    request.path == path || request.path.start_with?("#{path}/")
  end

  def repair_update_cancel_path(repair_update, original_parent_id: nil)
    parent_id = original_parent_id.presence || repair_update.repair_request_id

    if parent_id.present? && RepairRequest.exists?(id: parent_id)
      repair_request_path(parent_id, anchor: "repair_updates")
    else
      repair_updates_path
    end
  end
end
