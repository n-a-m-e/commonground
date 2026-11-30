package commonground.screens

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import commonground.components.*
import commonground.model.*

@Composable
fun ParentScreen(request: FriendshipRequest, onApprove: () -> Unit, onDecline: () -> Unit, onRevoke: () -> Unit, onReset: () -> Unit) {
    RoleScreen("Parent", "My family", "Review and manage your child's connections.") {
        InfoCard("My child") {
            PersonRow(request.child.initials, request.child.name, request.child.detail)
        }
        InfoCard("Friendship requests") {
            if (request.state == FriendshipState.None) {
                Text("No pending friendship requests.")
            } else {
                PersonRow(request.friend.initials, request.friend.name, request.friend.detail)
                StatusLabel(when (request.state) {
                    FriendshipState.Pending -> "Awaiting your decision"
                    FriendshipState.Approved -> "Approved"
                    FriendshipState.Declined -> "Declined"
                    FriendshipState.Revoked -> "Revoked"
                    FriendshipState.None -> "No request"
                })
                when (request.state) {
                    FriendshipState.Pending -> {
                        Text("Allow this connection? You can change your decision later.")
                        Button(onClick = onApprove, modifier = Modifier.fillMaxWidth()) { Text("Approve friendship") }
                        OutlinedButton(onClick = onDecline, modifier = Modifier.fillMaxWidth()) { Text("Decline") }
                    }
                    FriendshipState.Approved -> OutlinedButton(onClick = onRevoke, modifier = Modifier.fillMaxWidth()) { Text("Revoke permission") }
                    else -> OutlinedButton(onClick = onReset, modifier = Modifier.fillMaxWidth()) { Text("Reset preview") }
                }
            }
        }
        InfoCard("Communication permissions") {
            Text("Structured messages with approved contacts")
            Text("Audio messages: not enabled in this preview")
        }
        Text("Simulated decisions only. No actual permission is granted.", style = MaterialTheme.typography.bodySmall)
    }
}
