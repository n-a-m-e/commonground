package commonground.model

enum class FriendshipState { None, Pending, Approved, Declined, Revoked }

data class CommunitySummary(val name: String, val membershipDescription: String, val members: Int, val pending: Int)
data class FriendSummary(val initials: String, val name: String, val detail: String)

data class FriendshipRequest(val child: FriendSummary, val friend: FriendSummary, val state: FriendshipState)

data class ChildHomeState(val childName: String, val friend: FriendSummary, val friendship: FriendshipState, val sentMessage: String? = null)

enum class MessageChoice(val wording: String) {
    Invite("Would you like to play together?"),
    Thanks("Thank you for helping me."),
    Boundary("I need some space right now."),
    Disagree("I see it differently.")
}
