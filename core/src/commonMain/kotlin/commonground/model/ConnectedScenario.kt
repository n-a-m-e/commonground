package commonground.model

enum class PreviewFamily { A, B }

/** In-memory fictional simulation, not production authorisation. */
data class ConnectedScenario(
    val memberA: Boolean = false,
    val memberB: Boolean = false,
    val requested: Boolean = false,
    val approvalA: FriendshipState = FriendshipState.Pending,
    val approvalB: FriendshipState = FriendshipState.Pending,
    val messages: List<PreviewMessage> = emptyList(),
) {
    val membersVerified: Boolean get() = memberA && memberB
    val pendingMemberships: Int get() = (if (memberA) 0 else 1) + (if (memberB) 0 else 1)
    fun isMember(family: PreviewFamily): Boolean = if (family == PreviewFamily.A) memberA else memberB
    fun ownApproval(family: PreviewFamily): FriendshipState = if (family == PreviewFamily.A) approvalA else approvalB

    val friendship: FriendshipState get() = when {
        !requested -> FriendshipState.None
        approvalA == FriendshipState.Revoked || approvalB == FriendshipState.Revoked -> FriendshipState.Revoked
        approvalA == FriendshipState.Declined || approvalB == FriendshipState.Declined -> FriendshipState.Declined
        membersVerified && approvalA == FriendshipState.Approved && approvalB == FriendshipState.Approved -> FriendshipState.Approved
        else -> FriendshipState.Pending
    }

    fun parentState(family: PreviewFamily): FriendshipState =
        if (friendship == FriendshipState.Pending) ownApproval(family) else friendship

    fun verify(family: PreviewFamily): ConnectedScenario =
        if (family == PreviewFamily.A) copy(memberA = true) else copy(memberB = true)

    fun request(): ConnectedScenario =
        if (membersVerified && !requested) copy(requested = true) else this

    fun decide(family: PreviewFamily, decision: FriendshipState): ConnectedScenario {
        if (!membersVerified || !requested) return this
        val allowed = when (decision) {
            FriendshipState.Approved, FriendshipState.Declined ->
                friendship == FriendshipState.Pending && ownApproval(family) == FriendshipState.Pending
            FriendshipState.Revoked ->
                (friendship == FriendshipState.Pending || friendship == FriendshipState.Approved) &&
                    ownApproval(family) == FriendshipState.Approved
            else -> false
        }
        if (!allowed) return this
        return if (family == PreviewFamily.A) copy(approvalA = decision) else copy(approvalB = decision)
    }

    fun send(family: PreviewFamily, choice: MessageChoice): ConnectedScenario =
        if (membersVerified && friendship == FriendshipState.Approved)
            copy(messages = messages + PreviewMessage(if (family == PreviewFamily.A) "Emma" else "Mia", choice.wording))
        else this
}
