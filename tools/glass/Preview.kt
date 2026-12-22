@file:OptIn(kotlinx.cinterop.ExperimentalForeignApi::class)
package dev.piko.ui.ios

import platform.Foundation.NSHomeDirectory
import platform.Foundation.NSFileManager

import dev.piko.shared.data.*
import io.github.nihildigit.pikpak.Session
import io.ktor.client.HttpClient
import io.ktor.client.engine.mock.*
import io.ktor.http.*
import kotlinx.coroutines.CoroutineScope

private const val demo = "preview@example.invalid"
private object PreviewStore : PikoSessionStore {
    override suspend fun loadAccounts() = SavedAccounts(demo, listOf(SavedAccount(demo)))
    override suspend fun saveAccounts(accounts: SavedAccounts) = Unit
    override suspend fun load(account: String) = Session(accessToken = "OFFLINE", refreshToken = "TEST", sub = "UID", expiresAt = 4_000_000_000L)
    override suspend fun save(account: String, session: Session) = Unit
    override suspend fun clear(account: String) = Unit
    override suspend fun loadCredentials(account: String): PikoCredentials? = null
    override suspend fun saveCredentials(account: String, password: String) = Unit
    override suspend fun clearCredentials(account: String) = Unit
    override suspend fun loadArchivePasswords(account: String) = ""
    override suspend fun saveArchivePasswords(account: String, serialized: String) = Unit
}

internal fun previewManager(scope: CoroutineScope): PikoClientManager {
    val docs = NSHomeDirectory() + "/Documents/"
    dev.piko.ui.glassVideoPath = docs + "play.mp4"
    dev.piko.ui.glassPlayRequested = { NSFileManager.defaultManager.fileExistsAtPath(docs + "play") }
    val folders = (1..28).joinToString(",") {
        """{"id":"folder$it","parent_id":"","name":"Travel $it","kind":"drive#folder","phase":"PHASE_TYPE_COMPLETE","size":"0","created_time":"2026-08-01T12:00:00.000Z","modified_time":"2026-08-01T12:00:00.000Z"}"""
    }
    val client = HttpClient(MockEngine { request ->
        val path = request.url.encodedPath
        val result = when {
            path.endsWith("/user/me") -> """{"sub":"UID","name":"Preview","email":"$demo","created_at":"2024-03-01T00:00:00.000Z"}"""
            path.endsWith("/drive/v1/about") -> """{"kind":"drive#about","quota":{"kind":"drive#quota","limit":"107374182400","usage":"0","usage_in_trash":"0"}}"""
            path.endsWith("/drive/v1/files") && request.url.parameters["parent_id"].isNullOrEmpty() -> """{"files":[$folders],"next_page_token":""}"""
            else -> """{"files":[],"tasks":[],"events":[],"next_page_token":""}"""
        }
        respond(result, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
    })
    return PikoClientManager(PreviewStore, scope, httpClient = client)
}
