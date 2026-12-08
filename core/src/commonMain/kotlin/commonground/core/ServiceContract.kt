package commonground.core

/** Shared service contract; no platform, transport or UI dependency. */
object ServiceContract {
    const val HEALTH_PATH = "/health"
    const val READY_PATH = "/ready"
    const val HEALTH_RESPONSE = "ok"
}
