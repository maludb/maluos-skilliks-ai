<?php
declare(strict_types=1);

/**
 * The command bar (chat-actions), run by the kernel (sign-on-and-directory.md §5): the utterance
 * goes to the kernel's chat endpoint as the acting person; ONE turn of the application's expert (the
 * Implementation Coordinator, os/expert.md) answers. The application holds no model key. When the assistant cannot
 * answer, the reply says so and that the screens still work by hand (UX-06, NFR-03): nothing here blocks a record. Renders the reply and the actions; fires HX-Trigger per entity changed.
 */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';

require_login();
require_post();
verify_csrf();
require_human();
$pdo = db();

$utterance = trim((string) ($_POST['message'] ?? ''));
$screen = request_string('screen');
$recordId = request_integer('record_id');
if ($utterance === '' || mb_strlen($utterance) > 2000) {
    http_response_code(422);
    echo view('shared/assistant-reply.php', ['error' => 'Say what you want in a sentence or two.']);
    exit;
}
$_SESSION['assistant_conversation'] ??= 'skilliks-' . bin2hex(random_bytes(8));
$conversation = (string) $_SESSION['assistant_conversation'];

log_activity($pdo, 'assistant.message', null, null, ['screen' => $screen, 'after' => ['excerpt' => mb_substr($utterance, 0, 200), 'record_id' => $recordId]]);

$answer = kernel_call('POST', '/api/v1/agents/chat.php?agent=expert', [
    'utterance' => $utterance, 'screen' => $screen,
    'context' => ['record_id' => $recordId, 'application' => app_key()],
    'conversation_id' => $conversation, 'wait' => 60,
], ['X-Acting-Member: ' . current_member_id()], 75);            // the kernel holds the request up to `wait`

$refusals = [
    400 => 'The kernel did not know who was asking.',
    403 => 'You are not allowed to use the assistant here.',
    404 => 'The assistant has not been hired yet: a super-admin does that in the kernel. Everything still works by hand.',
    409 => 'The expert is busy; try again in a moment.',
    422 => 'Say what you want in a sentence or two.',
];
if ($answer === null) {
    // 200: an unavailable assistant is an answer the person must see, not a failed save (UX-06).
    header('X-Assistant: unavailable');
    echo view('shared/assistant-reply.php', ['error' => 'The assistant is not reachable right now. Everything on this screen still works by hand.']);
    exit;
}
$body = $answer['body'] ?? [];
if ($answer['status'] >= 400) {
    header('X-Assistant: refused-' . $answer['status']);
    echo view('shared/assistant-reply.php', ['error' => $refusals[$answer['status']] ?? (string) ($body['error']['message'] ?? 'The assistant could not answer. Everything on this screen still works by hand.')]);
    exit;
}
// A long run: poll until finished or the wait is spent.
$deadline = time() + 55;
while ($answer['status'] === 202 && empty($body['finished']) && time() < $deadline && !empty($body['run_id'])) {
    usleep(1500000);
    $answer = kernel_call('GET', '/api/v1/agents/chat.php?run=' . (int) $body['run_id'], null, [], 20);
    $body = $answer['body'] ?? [];
    if ($answer === null || $answer['status'] >= 400) {
        break;
    }
}
$actions = is_array($body['actions'] ?? null) ? $body['actions'] : [];
$events = [];
foreach ($actions as $a) {
    // An action is {entity}_{verb} (docs/skilliks-action-manifest.md); the screens refresh on {entity}Changed.
    if (($a['status'] ?? '') === 'ok' && preg_match('/^([a-z]+?)(?:_[a-z]+)+$/', (string) ($a['tool'] ?? ''), $m) && $m[1] !== 'propose') {
        $events[] = $m[1] . 'Changed';
    }
}
if ($events !== []) {
    hx_trigger(implode(', ', array_unique($events)));
}
log_activity($pdo, 'assistant.reply', null, null, ['screen' => $screen, 'after' => [
    'run_id' => $body['run_id'] ?? null, 'status' => $body['status'] ?? null, 'actions' => count($actions), 'cost' => $body['cost'] ?? null]]);
echo view('shared/assistant-reply.php', ['reply' => (string) ($body['reply'] ?? ''), 'status' => (string) ($body['status'] ?? ''),
    'actions' => $actions, 'approval' => $body['approval_request_id'] ?? null, 'finished' => !empty($body['finished'])]);
