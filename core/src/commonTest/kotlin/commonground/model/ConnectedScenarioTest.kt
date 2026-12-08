package commonground.model

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Fictional UI simulation only. Not a test of production permission enforcement. */
class ConnectedScenarioTest {
    private val a = PreviewFamily.A
    private val b = PreviewFamily.B
    private fun pending() = ConnectedScenario().verify(a).verify(b).request()
    private fun approved() = pending().decide(a, FriendshipState.Approved).decide(b, FriendshipState.Approved)

    @Test fun bothMembershipsRequiredBeforeRequest() {
        val initial = ConnectedScenario()
        assertEquals(2, initial.pendingMemberships)
        assertEquals(initial, initial.request())
        val one = initial.verify(a)
        assertEquals(1, one.pendingMemberships)
        assertEquals(one, one.request())
        assertEquals(FriendshipState.Pending, one.verify(b).request().friendship)
    }
    @Test fun bothApprovalsRequiredBeforeMessaging() {
        val one = pending().decide(a, FriendshipState.Approved)
        assertEquals(FriendshipState.Pending, one.friendship)
        assertTrue(one.send(a, MessageChoice.Invite).messages.isEmpty())
        val both = one.decide(b, FriendshipState.Approved)
        assertEquals(FriendshipState.Approved, both.friendship)
        assertEquals(listOf(PreviewMessage("Emma", MessageChoice.Invite.wording)), both.send(a, MessageChoice.Invite).messages)
    }
    @Test fun declineIsTerminalInTheExistingSimulation() {
        val declined = pending().decide(b, FriendshipState.Declined)
        assertEquals(FriendshipState.Declined, declined.friendship)
        assertEquals(declined, declined.decide(b, FriendshipState.Approved))
        assertTrue(declined.send(a, MessageChoice.Thanks).messages.isEmpty())
    }
    @Test fun revocationPreventsNewMessagesWithoutErasingExistingHistory() {
        val sent = approved().send(a, MessageChoice.Invite)
        val revoked = sent.decide(b, FriendshipState.Revoked)
        assertEquals(FriendshipState.Revoked, revoked.friendship)
        assertEquals(sent.messages, revoked.send(a, MessageChoice.Thanks).messages)
    }
}
