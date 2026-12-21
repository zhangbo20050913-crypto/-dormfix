import { Controller } from "@hotwired/stimulus"

// Progressive client-side validation for the record forms. The server remains
// authoritative: this controller only prevents obvious invalid submits and
// places readable messages beside the offending controls.
export default class extends Controller {
  connect() {
    this.element.noValidate = true
    this.onFieldChange = this.onFieldChange.bind(this)
    this.element.addEventListener("input", this.onFieldChange, true)
    this.element.addEventListener("change", this.onFieldChange, true)
  }

  disconnect() {
    this.element.removeEventListener("input", this.onFieldChange, true)
    this.element.removeEventListener("change", this.onFieldChange, true)
  }

  validate(event) {
    this.clearErrors()
    const invalidFields = this.fields().filter((field) => this.messageFor(field))

    if (invalidFields.length === 0) return

    invalidFields.forEach((field) => this.showError(field, this.messageFor(field)))
    event.preventDefault()
    invalidFields[0].focus()
  }

  onFieldChange(event) {
    const field = event.target
    if (!(field instanceof HTMLElement) || !this.fields().includes(field)) return
    if (!this.hasError(field)) return

    const message = this.messageFor(field)
    if (message) this.showError(field, message)
    else this.removeError(field)
  }

  fields() {
    return Array.from(this.element.elements).filter(
      (field) => field instanceof HTMLElement && field.willValidate && field.type !== "hidden"
    )
  }

  messageFor(field) {
    const value = (field.value || "").trim()
    const label = this.labelFor(field)

    if (field.required && value === "") return `${label} is required.`
    if (field.maxLength > 0 && (field.value || "").length > field.maxLength) {
      return `${label} must be ${field.maxLength} characters or fewer.`
    }
    if (field.validity.typeMismatch) {
      return field.type === "email" ? "Enter a valid email address." : "Enter a valid value."
    }
    if (field.validity.patternMismatch) return `${label} is not in the expected format.`
    if (field.validity.tooShort) return `${label} must be at least ${field.minLength} characters.`
    if (field.validity.rangeUnderflow) return `${label} must be at least ${field.min}.`
    if (field.validity.rangeOverflow) return `${label} must be at most ${field.max}.`
    if (!field.validity.valid) return `Please check ${label}.`
    return null
  }

  labelFor(field) {
    const key = field.id || field.name
    const label = key ? this.element.querySelector(`label[for="${CSS.escape(key)}"]`) : null
    return label?.textContent.trim().replace(/\s+/g, " ") || "This field"
  }

  keyFor(field) {
    return field.id || field.name
  }

  errorFor(field) {
    const wrapper = field.closest(".field") || field.parentElement
    const key = this.keyFor(field)
    return key ? wrapper?.querySelector(`[data-client-error-for="${CSS.escape(key)}"]`) : null
  }

  hasError(field) {
    return Boolean(this.errorFor(field))
  }

  showError(field, message) {
    const wrapper = field.closest(".field") || field.parentElement
    const key = this.keyFor(field)
    if (!wrapper || !key) return

    let error = this.errorFor(field)
    if (!error) {
      error = document.createElement("p")
      error.className = "field-error client-error"
      error.dataset.clientErrorFor = key
      error.id = `client_${key}_error`
      wrapper.appendChild(error)
    }

    error.textContent = message
    field.setAttribute("aria-invalid", "true")

    const ids = new Set((field.getAttribute("aria-describedby") || "").split(/\s+/).filter(Boolean))
    ids.add(error.id)
    field.setAttribute("aria-describedby", [...ids].join(" "))
  }

  clearErrors() {
    this.fields().forEach((field) => this.removeError(field))
    this.element.querySelectorAll("[data-client-error-for]").forEach((error) => error.remove())
  }

  removeError(field) {
    const error = this.errorFor(field)
    if (!error) return

    const errorId = error.id
    error.remove()

    const ids = (field.getAttribute("aria-describedby") || "")
      .split(/\s+/)
      .filter((id) => id && id !== errorId)
    if (ids.length > 0) field.setAttribute("aria-describedby", ids.join(" "))
    else field.removeAttribute("aria-describedby")

    const wrapper = field.closest(".field") || field.parentElement
    if (!wrapper?.querySelector("[data-server-error]")) field.removeAttribute("aria-invalid")
  }
}
