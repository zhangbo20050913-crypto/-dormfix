module ApplicationHelper
  def field_error_id(record, attribute)
    "#{record.model_name.param_key}_#{attribute}_error"
  end

  def field_error(record, attribute)
    messages = record.errors.full_messages_for(attribute)
    return if messages.empty?

    content_tag(:p, messages.to_sentence, class: "field-error", id: field_error_id(record, attribute))
  end

  def field_aria(record, attribute)
    return {} unless record.errors[attribute].any?

    { aria: { invalid: true, describedby: field_error_id(record, attribute) } }
  end

  def nav_active?(path)
    request.path == path || request.path.start_with?("#{path}/")
  end
end
