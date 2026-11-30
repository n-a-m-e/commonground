package commonground.preview

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import commonground.components.InfoCard
import commonground.model.*
import commonground.screens.*
import commonground.theme.CommonGroundTheme

private val emma = FriendSummary("EW", "Emma Wilson", "Fictional community member")
private val mia = FriendSummary("ML", "Mia Lewis", "Fictional community member")

@Composable
private fun RolePanel(title: String, content: @Composable () -> Unit) {
    Column(Modifier.width(380.dp).fillMaxHeight(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(title, style = MaterialTheme.typography.titleMedium, modifier = Modifier.padding(horizontal = 8.dp))
        Surface(
            modifier = Modifier.fillMaxWidth().weight(1f),
            shape = MaterialTheme.shapes.medium,
            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        ) { content() }
    }
}

@Composable
fun ConnectedScenarioBoard() {
    var state by remember { mutableStateOf(ConnectedScenario()) }
    var reviewing by remember { mutableStateOf(true) }
    var helpFor by remember { mutableStateOf<String?>(null) }

    Surface(Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                Column(Modifier.weight(1f)) {
                    Text("CommonGround · connected scenario", style = MaterialTheme.typography.headlineSmall)
                    Text("Fictional data · verify memberships, request a friendship, approve on both parent screens, exchange messages, then revoke.")
                }
                OutlinedButton(onClick = {
                    state = ConnectedScenario()
                    reviewing = true
                    helpFor = null
                }) { Text("Reset all five views") }
            }
            Row(Modifier.fillMaxWidth().weight(1f).horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                RolePanel("1 · Organisation") {
                    OrganisationScreen(
                        community = CommunitySummary("Greenwood Primary", "Official community · sample", 122 + 2 - state.pendingMemberships, state.pendingMemberships),
                        onReviewMembership = { reviewing = !reviewing },
                        membershipReview = {
                            if (reviewing) InfoCard("Fictional membership review") {
                                PreviewFamily.entries.forEach { family ->
                                    val name = if (family == PreviewFamily.A) "Emma · Family A" else "Mia · Family B"
                                    Text(name)
                                    if (state.isMember(family)) Text("Membership verified")
                                    else Button(onClick = { state = state.verify(family) }, modifier = Modifier.fillMaxWidth()) {
                                        Text("Verify membership")
                                    }
                                }
                            }
                        },
                    )
                }
                PreviewFamily.entries.forEach { family ->
                    val isA = family == PreviewFamily.A
                    val ownChild = if (isA) emma else mia
                    val otherChild = if (isA) mia else emma
                    val suffix = if (isA) "A" else "B"
                    val name = if (isA) "Emma" else "Mia"
                    val membership = if (state.isMember(family)) "Community membership verified" else "Awaiting community verification"
                    RolePanel(if (isA) "2 · Parent A" else "4 · Parent B") {
                        ParentScreen(
                            request = FriendshipRequest(ownChild, otherChild, state.parentState(family)),
                            onApprove = { state = state.decide(family, FriendshipState.Approved) },
                            onDecline = { state = state.decide(family, FriendshipState.Declined) },
                            onRevoke = { state = state.decide(family, FriendshipState.Revoked) },
                            onReset = {},
                            roleLabel = "Parent $suffix",
                            membershipNotice = membership,
                            awaitingOtherApproval = state.friendship == FriendshipState.Pending,
                            showReset = false,
                        )
                    }
                    RolePanel(if (isA) "3 · Child A" else "5 · Child B") {
                        ChildScreen(
                            state = ChildHomeState(name, otherChild, state.friendship,
                                canDiscover = state.membersVerified, membershipNotice = membership,
                                conversation = state.messages),
                            onRequest = { state = state.request() },
                            onMessage = { state = state.send(family, it) },
                            onHelp = { helpFor = name },
                            roleLabel = "Child $suffix",
                        )
                    }
                }
            }
        }
    }
    helpFor?.let { name ->
        AlertDialog(
            onDismissRequest = { helpFor = null },
            title = { Text("Help for $name") },
            text = { Text("Fictional help dialog only. No report is sent. Help remains available even when messaging is restricted.") },
            confirmButton = { TextButton(onClick = { helpFor = null }) { Text("Close") } },
        )
    }
}

@Preview(name = "Five connected roles", group = "Connected demo", widthDp = 2000, heightDp = 1000)
@Composable
fun ConnectedRolesScreenPreview() = CommonGroundTheme { ConnectedScenarioBoard() }
