package example.app

import example.core.greeting
import example.shared.exclaim
import io.ktor.server.application.Application
import io.ktor.server.engine.embeddedServer
import io.ktor.server.netty.Netty
import io.ktor.server.response.respondText
import io.ktor.server.routing.get
import io.ktor.server.routing.routing

fun Application.referenceModule() {
    routing {
        get("/health") {
            call.respondText(exclaim(greeting("nix")))
        }
    }
}

fun main(args: Array<String>) {
    if (args.firstOrNull() == "--serve") {
        embeddedServer(Netty, host = "127.0.0.1", port = 8080,
            module = Application::referenceModule).start(wait = true)
    } else {
        println(exclaim(greeting("nix")))
    }
}
