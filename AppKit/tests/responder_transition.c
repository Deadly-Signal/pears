// SPDX-License-Identifier: MIT
#include "../src/window/responder_transition.h"
#include <assert.h>
#include <stdio.h>

typedef struct { int resign_ok, become_ok, resign_count, become_count; } Fake;
static int resign(void *context, void *responder)
{
    Fake *fake = context;
    assert(responder);
    fake->resign_count++;
    return fake->resign_ok;
}
static int become(void *context, void *responder)
{
    Fake *fake = context;
    assert(responder);
    fake->become_count++;
    return fake->become_ok;
}
int main(void)
{
    int window, old, next;
    void *selected = 0;
    Fake fake = {1, 1, 0, 0};
    PearsResponderCallbacks callbacks = {resign, become};
    assert(pears_responder_transition(&fake, &callbacks, &window, &old, &old, &selected));
    assert(selected == &old && fake.resign_count == 0);
    fake.resign_ok = 0;
    assert(!pears_responder_transition(&fake, &callbacks, &window, &old, &next, &selected));
    assert(selected == &old && fake.become_count == 0);
    fake.resign_ok = 1;
    fake.become_ok = 0;
    assert(pears_responder_transition(&fake, &callbacks, &window, &old, &next, &selected));
    assert(selected == &window && fake.become_count == 1);
    fake.become_ok = 1;
    assert(pears_responder_transition(&fake, &callbacks, &window, &old, &next, &selected));
    assert(selected == &next && fake.become_count == 2);
    assert(pears_responder_transition(&fake, &callbacks, &window, &next, NULL, &selected));
    assert(selected == &window && fake.become_count == 2);
    puts("responder transition: PASS refusal, fallback, success and nil");
    return 0;
}
