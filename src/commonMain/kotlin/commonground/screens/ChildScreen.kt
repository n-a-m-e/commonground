package commonground.screens

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import commonground.components.*
import commonground.model.*

@Composable
fun ChildScreen(state: ChildHomeState, onRequest: () -> Unit, onMessage: (MessageChoice) -> Unit, onHelp: () -> Unit) {
    RoleScreen("Child", "Hi, ${state.childName}!", "Connect with your community.") {
        InfoCard("My friends") {
            PersonRow(state.friend.initials, state.friend.name, state.friend.detail)
            when (state.friendship) {
                FriendshipState.None -> Button(onClick = onRequest, modifier = Modifier.fillMaxWidth()) { Text("Ask to be friends") }
                FriendshipState.Pending -> Text("Your request is waiting for approval.")
                FriendshipState.Approved -> StatusLabel("Approved friend")
                FriendshipState.Declined -> Text("This request was not approved.")
                FriendshipState.Revoked -> Text("You cannot send messages to this contact right now.")
            }
        }
        InfoCard("Let's talk") {
            if (state.friendship == FriendshipState.Approved) {
                Text("Choose something you would like to say.")
                MessageChoice.entries.forEach { choice ->
                    OutlinedButton(onClick = { onMessage(choice) }, modifier = Modifier.fillMaxWidth()) { Text(choice.wording) }
                }
                state.sentMessage?.let { Text("Preview message: $it", style = MaterialTheme.typography.bodyMedium) }
            } else Text("Messages are available with approved friends.")
        }
        InfoCard("Need help?") {
            Text("You can ask for help at any time.")
            OutlinedButton(onClick = onHelp, modifier = Modifier.fillMaxWidth()) { Text("Get help") }
        }
    }
}
