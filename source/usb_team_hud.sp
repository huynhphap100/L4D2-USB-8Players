#include <sourcemod>
#include <sdktools>
#include <l4d2_ems_hud>

#pragma semicolon 1
#pragma newdecls required

#define MAX_EXTRA_SLOTS 4
#define MAX_CARD_SLOTS 12

public Plugin myinfo = {
    name = "L4D2 USB Graphical 8-12 Player HUD",
    author = "Antigravity",
    description = "Bottom-left portrait cards with compact health bars for up to 12 survivors",
    version = "2.1"
};

ConVar g_hEnable;
ConVar g_hDecay;
Handle g_hTimer = null;

public void OnPluginStart() {
    g_hEnable = CreateConVar("usb_team_hud_enable", "1", "Enable graphical 8-12 player HUD (0=off, 1=on)", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_hDecay = FindConVar("pain_pills_decay_rate");
    HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
    AutoExecConfig(true, "usb_team_hud");
}

public void OnMapStart() {
    StartHudLoop();
}

public void OnMapEnd() {
    g_hTimer = null;
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast) {
    StartHudLoop();
}

void StartHudLoop() {
    if (!g_hEnable.BoolValue) {
        RemoveAllHUD();
        return;
    }
    EnableHUD();
    if (g_hTimer == null) {
        g_hTimer = CreateTimer(0.4, Timer_UpdateHud, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
    }
}

public Action Timer_UpdateHud(Handle timer) {
    if (!g_hEnable.BoolValue) {
        RemoveAllHUD();
        g_hTimer = null;
        return Plugin_Stop;
    }

    EnableHUD();

    // Map each active survivor to its matching portrait slot (0..7), overflow to 8..11
    int slotClient[MAX_CARD_SLOTS];
    for (int s = 0; s < MAX_CARD_SLOTS; s++) slotClient[s] = 0;

    int overflow[MAX_CARD_SLOTS];
    int overflowCount = 0;

    for (int i = 1; i <= MaxClients; i++) {
        if (!IsClientInGame(i) || GetClientTeam(i) != 2) continue;
        int pref = GetModelSlot(i);
        if (pref >= 0 && pref < 8 && slotClient[pref] == 0) {
            slotClient[pref] = i;
        } else if (overflowCount < MAX_CARD_SLOTS) {
            overflow[overflowCount++] = i;
        }
    }

    int ovIdx = 0;
    for (int s = 8; s < MAX_CARD_SLOTS && ovIdx < overflowCount; s++) {
        slotClient[s] = overflow[ovIdx++];
    }
    // If somehow a fixed slot was empty and overflow remains, place it cleanly
    for (int s = 0; s < 8 && ovIdx < overflowCount; s++) {
        if (slotClient[s] == 0) slotClient[s] = overflow[ovIdx++];
    }

    // Collect ordered active slots so grid has zero gaps
    int activeSlots[MAX_CARD_SLOTS];
    int activeCount = 0;
    for (int s = 0; s < MAX_CARD_SLOTS; s++) {
        if (slotClient[s] > 0) {
            activeSlots[activeCount++] = s;
        } else if (HUDSlotIsUsed(s)) {
            RemoveHUD(s);
        }
    }

    // Hide unused extra slots 12..14
    for (int s = MAX_CARD_SLOTS; s < MAX_SIZE_HUD; s++) {
        if (HUDSlotIsUsed(s)) RemoveHUD(s);
    }

    // Compact bottom-left grid (4 cards per row, 1 row if <=4, 2 rows if 5..8, 3 rows if 9..12)
    const float cardW = 0.200;
    const float cardH = 0.058;
    const float gapX = 0.007;
    const float gapY = 0.007;
    const float startX = 0.00;
    const float baseY = 0.928;

    int rows = (activeCount + 3) / 4;
    if (rows < 1) rows = 1;

    int flags = HUD_FLAG_ALIGN_LEFT | HUD_FLAG_TEAM_SURVIVORS;

    for (int idx = 0; idx < activeCount; idx++) {
        int slot = activeSlots[idx];
        int client = slotClient[slot];
        int col = idx % 4;
        int row = idx / 4; // 0 = top row of our bottom block
        int rowFromBottom = (rows - 1) - row;

        float x = startX + (col * (cardW + gapX));
        float y = baseY - (rowFromBottom * (cardH + gapY));

        HUDPlace(slot, x, y, cardW, cardH);
        RenderCard(slot, client, flags);
    }

    return Plugin_Continue;
}

void RenderCard(int slot, int client, int flags) {
    char name[64];
    GetClientName(client, name, sizeof(name));
    TruncateUtf8Chars(name, 10);

    if (!IsPlayerAlive(client)) {
        HUDSetLayout(slot, flags, "%s\nCHET", name);
        return;
    }

    int hp = GetClientHealth(client);
    int tempHp = GetTempHealth(client);
    bool incapped = (GetEntProp(client, Prop_Send, "m_isIncapacitated") != 0);
    bool pinned = IsSurvivorPinned(client);

    char bar[64];
    BuildHealthBar(hp, tempHp, 8, bar, sizeof(bar));

    if (pinned) {
        HUDSetLayout(slot, flags | HUD_FLAG_BLINK, "%s\nTOM! %d", name, hp);
    } else if (incapped) {
        HUDSetLayout(slot, flags | HUD_FLAG_BLINK, "%s\nNGA! %d", name, hp);
    } else {
        HUDSetLayout(slot, flags, "%s\n%s %d", name, bar, hp + tempHp);
    }
}

void TruncateUtf8Chars(char[] str, int maxChars) {
    int i = 0;
    int chars = 0;
    while (str[i] != '\0') {
        if (chars >= maxChars) {
            str[i] = '\0';
            return;
        }
        int c = view_as<int>(str[i]) & 0xFF;
        int step = 1;
        if ((c & 0xE0) == 0xC0) step = 2;
        else if ((c & 0xF0) == 0xE0) step = 3;
        else if ((c & 0xF8) == 0xF0) step = 4;

        for (int k = 1; k < step; k++) {
            if (str[i + k] == '\0' || ((view_as<int>(str[i + k]) & 0xC0) != 0x80)) {
                str[i] = '\0';
                return;
            }
        }
        i += step;
        chars++;
    }
}

void BuildHealthBar(int hp, int tempHp, int segments, char[] out, int maxlen) {
    out[0] = '\0';
    int totalHp = hp + tempHp;
    int filled = RoundToNearest((float(totalHp) / 100.0) * float(segments));
    if (totalHp > 0 && filled < 1) filled = 1;
    if (filled > segments) filled = segments;

    for (int i = 0; i < segments; i++) {
        if (i < filled) {
            StrCat(out, maxlen, "█");
        } else {
            StrCat(out, maxlen, "─");
        }
    }
}

int GetModelSlot(int client) {
    char model[128];
    GetClientModel(client, model, sizeof(model));
    if (StrContains(model, "gambler", false) != -1) return 0;
    if (StrContains(model, "producer", false) != -1) return 1;
    if (StrContains(model, "coach", false) != -1) return 2;
    if (StrContains(model, "mechanic", false) != -1) return 3;
    if (StrContains(model, "namvet", false) != -1) return 4;
    if (StrContains(model, "teenangst", false) != -1) return 5;
    if (StrContains(model, "biker", false) != -1) return 6;
    if (StrContains(model, "manager", false) != -1) return 7;
    return -1;
}

int GetTempHealth(int client) {
    float buffer = GetEntPropFloat(client, Prop_Send, "m_healthBuffer");
    float bufTime = GetEntPropFloat(client, Prop_Send, "m_healthBufferTime");
    float decay = (g_hDecay != null) ? g_hDecay.FloatValue : 0.27;
    float elapsed = GetGameTime() - bufTime;
    int temp = RoundToFloor(buffer - (elapsed * decay));
    return (temp > 0) ? temp : 0;
}

bool IsSurvivorPinned(int client) {
    if (GetEntPropEnt(client, Prop_Send, "m_pummelAttacker") > 0) return true;
    if (GetEntPropEnt(client, Prop_Send, "m_pounceAttacker") > 0) return true;
    if (GetEntPropEnt(client, Prop_Send, "m_tongueOwner") > 0) return true;
    if (GetEntPropEnt(client, Prop_Send, "m_jockeyAttacker") > 0) return true;
    if (GetEntPropEnt(client, Prop_Send, "m_carryAttacker") > 0) return true;
    return false;
}
