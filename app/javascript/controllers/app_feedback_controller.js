import { Controller } from "@hotwired/stimulus"

const NETWORK_MESSAGE = "We could not reach the server. Check your connection and try again."
const SERVER_MESSAGE = "The server could not complete that request. Please try again."
const FRAME_MESSAGE = "This section could not be loaded. Please try again."
const FRAME_FALLBACK = "__frame_focus_fallback__"

// One place for Turbo-wide client feedback: in-flight submit locks, readable
// error messages with retry, and focus preservation across frame renders.
// It does not fetch data itself; Turbo requests and server HTML stay the
// single source of truth.
export default class extends Controller {
  static targets = ["errorPanel", "errorMessage"]

  connect() {
    this.retryAction = null
    this.lastSubmitForm = null
    this.lastLink = null
    this.focusKey = null

    this.onSubmitStart = this.onSubmitStart.bind(this)
    this.onSubmitEnd = this.onSubmitEnd.bind(this)
    this.onBeforeFetchResponse = this.onBeforeFetchResponse.bind(this)
    this.onFetchError = this.onFetchError.bind(this)
    this.onFrameMissing = this.onFrameMissing.bind(this)
    this.onBeforeFrameRender = this.onBeforeFrameRender.bind(this)
    this.onFrameLoad = this.onFrameLoad.bind(this)
    this.onBeforeStreamRender = this.onBeforeStreamRender.bind(this)
    this.onClick = this.onClick.bind(this)

    document.addEventListener("turbo:submit-start", this.onSubmitStart)
    document.addEventListener("turbo:submit-end", this.onSubmitEnd)
    document.addEventListener("turbo:before-fetch-response", this.onBeforeFetchResponse)
    document.addEventListener("turbo:fetch-request-error", this.onFetchError)
    document.addEventListener("turbo:frame-missing", this.onFrameMissing)
    document.addEventListener("turbo:before-frame-render", this.onBeforeFrameRender)
    document.addEventListener("turbo:frame-load", this.onFrameLoad)
    document.addEventListener("turbo:before-stream-render", this.onBeforeStreamRender)
    document.addEventListener("turbo:click", this.onClick)
  }

  disconnect() {
    document.removeEventListener("turbo:submit-start", this.onSubmitStart)
    document.removeEventListener("turbo:submit-end", this.onSubmitEnd)
    document.removeEventListener("turbo:before-fetch-response", this.onBeforeFetchResponse)
    document.removeEventListener("turbo:fetch-request-error", this.onFetchError)
    document.removeEventListener("turbo:frame-missing", this.onFrameMissing)
    document.removeEventListener("turbo:before-frame-render", this.onBeforeFrameRender)
    document.removeEventListener("turbo:frame-load", this.onFrameLoad)
    document.removeEventListener("turbo:before-stream-render", this.onBeforeStreamRender)
    document.removeEventListener("turbo:click", this.onClick)
  }

  onSubmitStart(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement)) return

    this.lastSubmitForm = form
    this.lastLink = null
    this.hideError()
    this.lockSubmitters(form)
  }

  onSubmitEnd(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement)) return

    this.unlockSubmitters(form)

    const detail = event.detail || {}
    if (!detail.success && detail.error && this.errorPanelTarget.hidden) {
      this.showError(NETWORK_MESSAGE, this.formRetry(form))
    }
  }

  onBeforeFetchResponse(event) {
    const response = event.detail?.fetchResponse
    if (!response || response.statusCode < 500) return

    event.preventDefault()
    if (this.lastSubmitForm) this.unlockSubmitters(this.lastSubmitForm)
    this.showError(SERVER_MESSAGE, this.retryPlan(event))
  }

  onFetchError(event) {
    event.preventDefault()
    if (this.lastSubmitForm) this.unlockSubmitters(this.lastSubmitForm)
    this.showError(NETWORK_MESSAGE, this.retryPlan(event))
  }

  onFrameMissing(event) {
    const frame = event.target
    if (!(frame instanceof HTMLElement) || frame.localName !== "turbo-frame") return

    event.preventDefault()
    this.showError(FRAME_MESSAGE, this.frameMissingRetry(event))
  }

  onBeforeFrameRender(event) {
    const frame = event.target
    if (!(frame instanceof HTMLElement) || frame.localName !== "turbo-frame") return

    const active = document.activeElement
    if (active instanceof HTMLElement && frame.contains(active)) {
      const isSubmitter = active.matches('input[type="submit"], button[type="submit"], button:not([type])')
      this.focusKey = isSubmitter ? FRAME_FALLBACK : (active.id || FRAME_FALLBACK)
    } else if (this.focusKey !== FRAME_FALLBACK) {
      // Turbo may detach the earlier form before this event fires; a form
      // submission in flight still means focus should return to this frame's
      // first fallback control once the new content is present.
      this.focusKey = this.lastSubmitForm instanceof HTMLFormElement ? FRAME_FALLBACK : null
    }
  }

  onFrameLoad(event) {
    const frame = event.target
    if (!(frame instanceof HTMLElement) || frame.localName !== "turbo-frame") return

    this.unlockSubmitters(this.lastSubmitForm)
    this.lastSubmitForm = null
    this.lastLink = null
    this.hideError()

    if (!this.focusKey) return

    const wanted = this.focusKey
    this.focusKey = null
    const byId = wanted === FRAME_FALLBACK ? null : frame.querySelector(`#${CSS.escape(wanted)}`)
    const target = byId instanceof HTMLElement ? byId : frame.querySelector("[data-frame-focus-fallback]")
    if (target instanceof HTMLElement) target.focus({ preventScroll: true })
  }

  onBeforeStreamRender(event) {
    const stream = event.target
    if (!(stream instanceof HTMLElement) || stream.localName !== "turbo-stream") return

    this.hideError()

    // After a streamed deletion replaces the flash region, move focus to the
    // confirmation message so keyboard and screen-reader users hear the result.
    if (stream.getAttribute("action") === "replace" && stream.getAttribute("target") === "flash") {
      const originalRender = event.detail.render
      event.detail.render = async (element) => {
        await originalRender(element)
        const notice = document.querySelector("#flash .flash-notice")
        if (notice instanceof HTMLElement) notice.focus({ preventScroll: false })
      }
    }
  }

  onClick(event) {
    const link = event.target instanceof HTMLAnchorElement
      ? event.target
      : event.target?.closest?.("a")
    if (!(link instanceof HTMLAnchorElement) || !link.isConnected) return

    // A frame-scoped link clicked while that frame is still busy would cancel
    // the in-flight request and can surface Turbo's internal AbortError.
    // Ignore that extra click until the current frame response has settled.
    const busyFrame = link.closest("turbo-frame[aria-busy='true']")
    if (busyFrame && link.getAttribute("data-turbo-frame") !== "_top") {
      event.preventDefault()
      return
    }

    this.lastLink = link
    this.lastSubmitForm = null
  }

  formRetry(form) {
    return () => {
      if (form instanceof HTMLFormElement && form.isConnected) form.requestSubmit()
    }
  }

  retryPlan(event) {
    const form = this.lastSubmitForm
    if (form instanceof HTMLFormElement && form.isConnected) return this.formRetry(form)

    const link = this.lastLink
    if (link instanceof HTMLAnchorElement && link.isConnected) {
      return () => {
        if (link.isConnected) link.click()
      }
    }

    const target = event.target instanceof Element ? event.target.closest("turbo-frame") : null
    if (target) {
      return () => {
        if (typeof target.reload === "function") target.reload()
        else if (target.src) target.setAttribute("src", target.src)
      }
    }

    const url = this.lastLink?.href || event.detail?.request?.url
    if (url) return () => window.location.assign(url)
    return null
  }

  // A missing frame is not fixed by replaying the same frame-scoped request.
  // Recover with a normal top-level navigation to the intended page instead.
  frameMissingRetry(event) {
    const link = this.lastLink
    if (link instanceof HTMLAnchorElement && link.isConnected) {
      return () => window.location.assign(link.href)
    }

    const form = this.lastSubmitForm
    if (form instanceof HTMLFormElement && form.isConnected && form.method.toLowerCase() === "get") {
      const query = new URLSearchParams(new FormData(form)).toString()
      const url = `${form.action}${query ? `?${query}` : ""}`
      return () => window.location.assign(url)
    }

    const frame = event.target instanceof Element ? event.target.closest("turbo-frame") : null
    const url = frame?.src || event.detail?.request?.url
    if (url) return () => window.location.assign(url)
    return null
  }

  lockSubmitters(form) {
    form.querySelectorAll('button[type="submit"], button:not([type]), input[type="submit"]').forEach((control) => {
      if (control.disabled) return
      control.disabled = true
      control.dataset.feedbackDisabled = "true"
    })
  }

  unlockSubmitters(form) {
    if (!(form instanceof HTMLFormElement)) return
    form.querySelectorAll("[data-feedback-disabled]").forEach((control) => {
      control.disabled = false
      delete control.dataset.feedbackDisabled
    })
  }

  showError(message, retryAction) {
    if (!this.hasErrorPanelTarget || !this.hasErrorMessageTarget) return

    this.retryAction = retryAction
    this.errorMessageTarget.textContent = message
    this.errorPanelTarget.hidden = false
    this.errorPanelTarget.focus({ preventScroll: false })
  }

  hideError() {
    if (this.hasErrorPanelTarget) this.errorPanelTarget.hidden = true
    this.retryAction = null
  }

  retry() {
    const action = this.retryAction
    this.hideError()
    this.focusKey = FRAME_FALLBACK
    if (action) action()
  }
}
