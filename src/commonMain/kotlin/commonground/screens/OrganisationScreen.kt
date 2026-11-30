package commonground.screens

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import commonground.components.*
import commonground.model.CommunitySummary

@Composable
fun OrganisationScreen(community: CommunitySummary, onReviewMembership: () -> Unit, membershipReview: (@Composable ColumnScope.() -> Unit)? = null) {
    RoleScreen("Organisation", community.name, "Community administration") {
        StatusLabel(community.membershipDescription)
        InfoCard("Community overview") {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                Column(Modifier.weight(1f)) {
                    Text(community.members.toString(), style = MaterialTheme.typography.headlineMedium)
                    Text("Members")
                }
                Column(Modifier.weight(1f)) {
                    Text(community.pending.toString(), style = MaterialTheme.typography.headlineMedium)
                    Text("Requests")
                }
            }
            if (community.pending > 0) Button(onClick = onReviewMembership, modifier = Modifier.fillMaxWidth()) { Text("Review membership requests") }
            else Text("No membership requests to review.")
        }
        membershipReview?.invoke(this)
        InfoCard("Announcements") {
            Text("Community welcome week", style = MaterialTheme.typography.titleSmall)
            Text("A fictional example of an organisation announcement.")
        }
        InfoCard("Community groups") {
            Text("School community")
            Text("Activities and clubs")
        }
        InfoCard("Privacy boundaries") {
            Text("Community administration does not grant access to private friendship decisions or personal conversations.")
        }
    }
}
