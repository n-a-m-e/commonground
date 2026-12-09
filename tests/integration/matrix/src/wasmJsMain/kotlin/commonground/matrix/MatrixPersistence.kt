package commonground.matrix

import de.connect2x.trixnity.client.MatrixClientConfiguration
import de.connect2x.trixnity.client.RepositoriesModule
import de.connect2x.trixnity.client.createDefaultEventContentSerializerMappingsModule
import de.connect2x.trixnity.client.createDefaultMatrixJsonModule
import de.connect2x.trixnity.client.store.Account
import de.connect2x.trixnity.client.store.StoreTransactionManager
import de.connect2x.trixnity.client.store.repository.AccountRepository
import de.connect2x.trixnity.client.store.repository.indexeddb.indexedDB
import de.connect2x.trixnity.core.model.UserId
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import org.koin.core.Koin
import org.koin.dsl.koinApplication
import org.koin.dsl.module

// Use the actual upstream module, following Trixnity's repository test setup.
private suspend fun withRepository(name: String, block: suspend (Koin) -> Unit) {
    val scope = CoroutineScope(Dispatchers.Default)
    val repositories = RepositoriesModule.indexedDB(name).create()
    val app = koinApplication {
        modules(listOf(repositories, module {
            single { MatrixClientConfiguration(storeTimelineEventContentUnencrypted = false) }
            single { scope }
        }, createDefaultEventContentSerializerMappingsModule(), createDefaultMatrixJsonModule()))
    }
    try {
        block(app.koin)
    } finally {
        scope.cancel()
        app.close()
    }
}

suspend fun verifyMatrixPersistence() {
    val name = "commonground-fictional-matrix-persistence"
    val account = Account(
        olmPickleKey = null, baseUrl = "https://matrix.invalid",
        userId = UserId("fictional", "matrix.invalid"), deviceId = "fictional",
        accessToken = null, refreshToken = null, syncBatchToken = "fictional-sync-token",
        filter = null, profile = null,
    )
    withRepository(name) { di ->
        val repository = di.get<AccountRepository>()
        di.get<StoreTransactionManager>().writeTransaction {
            repository.save(1, account)
            check(repository.get(1) == account)
        }
    }
    withRepository(name) { di ->
        val repository = di.get<AccountRepository>()
        di.get<StoreTransactionManager>().writeTransaction {
            check(repository.get(1) == account)
            repository.delete(1)
            check(repository.get(1) == null)
        }
    }
}
