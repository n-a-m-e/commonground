package commonground.preview

import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.tooling.preview.Preview
import commonground.model.*
import commonground.screens.*
import commonground.theme.CommonGroundTheme

// All names and numbers are invented solely for visual testing.
private val community = CommunitySummary("Greenwood Primary", "Official community · sample", 124, 3)
private val child = FriendSummary("EW", "Emma Wilson", "Fictional community member")
private val friend = FriendSummary("ML", "Mia Lewis", "Same school · fictional")
private val initialRequest = FriendshipRequest(child, friend, FriendshipState.Pending)

@Composable
private fun OrganisationExample() {
    var reviewing by remember { mutableStateOf(false) }
    OrganisationScreen(community, { reviewing = true })
    if (reviewing) AlertDialog(
        onDismissRequest = { reviewing = false },
        title = { Text("Membership requests") },
        text = { Text("3 fictional requests are awaiting review. Membership verification and approval are not implemented in this mockup.") },
        confirmButton = { TextButton(onClick = { reviewing = false }) { Text("Close") } },
    )
}

@Composable
private fun ParentExample(initial: FriendshipState) {
    var state by remember { mutableStateOf(initial) }
    ParentScreen(initialRequest.copy(state = state),
        onApprove = { state = FriendshipState.Approved },
        onDecline = { state = FriendshipState.Declined },
        onRevoke = { state = FriendshipState.Revoked },
        onReset = { state = FriendshipState.Pending })
}

@Composable
private fun ChildExample(initial: FriendshipState) {
    var state by remember { mutableStateOf(initial) }
    var message by remember { mutableStateOf<String?>(null) }
    var help by remember { mutableStateOf(false) }
    ChildScreen(ChildHomeState("Emma", friend, state, message),
        onRequest = { state = FriendshipState.Pending },
        onMessage = { message = it.wording },
        onHelp = { help = true })
    if (help) AlertDialog(
        onDismissRequest = { help = false },
        title = { Text("Ask for help") },
        text = { Text("This is a fictional preview. No report is sent. In a real service, a help route must be available even if messaging is restricted.") },
        confirmButton = { TextButton(onClick = { help = false }) { Text("Close") } },
    )
}

@Preview(name = "Organisation dashboard", group = "Organisation", widthDp = 390, heightDp = 844)
@Composable
fun OrganisationScreenPreview() = CommonGroundTheme { OrganisationExample() }

@Preview(name = "Organisation dashboard · wide", group = "Organisation", widthDp = 900, heightDp = 760)
@Composable
fun OrganisationWideScreenPreview() = CommonGroundTheme { OrganisationExample() }

@Preview(name = "Parent · pending request", group = "Parent", widthDp = 390, heightDp = 844)
@Composable
fun ParentPendingScreenPreview() = CommonGroundTheme { ParentExample(FriendshipState.Pending) }

@Preview(name = "Parent · approved", group = "Parent", widthDp = 390, heightDp = 844)
@Composable
fun ParentApprovedScreenPreview() = CommonGroundTheme { ParentExample(FriendshipState.Approved) }

@Preview(name = "Parent · empty", group = "Parent", widthDp = 390, heightDp = 844)
@Composable
fun ParentEmptyScreenPreview() = CommonGroundTheme { ParentExample(FriendshipState.None) }

@Preview(name = "Parent · declined", group = "Parent", widthDp = 390, heightDp = 844)
@Composable
fun ParentDeclinedScreenPreview() = CommonGroundTheme { ParentExample(FriendshipState.Declined) }

@Preview(name = "Parent · revoked", group = "Parent", widthDp = 390, heightDp = 844)
@Composable
fun ParentRevokedScreenPreview() = CommonGroundTheme { ParentExample(FriendshipState.Revoked) }

@Preview(name = "Child · discover friend", group = "Child", widthDp = 390, heightDp = 844)
@Composable
fun ChildDiscoverScreenPreview() = CommonGroundTheme { ChildExample(FriendshipState.None) }

@Preview(name = "Child · pending approval", group = "Child", widthDp = 390, heightDp = 844)
@Composable
fun ChildPendingScreenPreview() = CommonGroundTheme { ChildExample(FriendshipState.Pending) }

@Preview(name = "Child · structured messages", group = "Child", widthDp = 390, heightDp = 844)
@Composable
fun ChildMessagingScreenPreview() = CommonGroundTheme { ChildExample(FriendshipState.Approved) }

@Preview(name = "Child · permission revoked", group = "Child", widthDp = 390, heightDp = 844)
@Composable
fun ChildRevokedScreenPreview() = CommonGroundTheme { ChildExample(FriendshipState.Revoked) }
