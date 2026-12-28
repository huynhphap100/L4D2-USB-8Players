#include <sourcemod>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo = {
    name = "L4D2 USB Dynamic Horde Scaler",
    author = "Antigravity",
    description = "Dynamically scales common zombie and mob sizes based on active survivor count (1-12) and difficulty tier",
    version = "1.0"
};

ConVar g_hEnable;
ConVar g_hTier;

ConVar g_hCommonLimit;
ConVar g_hMegaMobSize;
ConVar g_hMobMinSize;
ConVar g_hMobMaxSize;

Handle g_hTimer = null;

// Lookup tables indexed by [tier - 1][survivorCount] for survivorCount = 0..12
static const int g_CommonLimit[3][13] = {
    {20, 20, 24, 27, 30, 32, 34, 36, 38, 40, 42, 44, 46}, // Tier 1: Vua tay
    {22, 22, 26, 30, 34, 38, 41, 45, 48, 51, 54, 57, 60}, // Tier 2: Kho cang
    {25, 25, 30, 35, 40, 45, 49, 54, 58, 62, 65, 69, 72}  // Tier 3: Dia nguc
};

static const int g_MegaMobSize[3][13] = {
    {32, 32, 38, 44, 50, 52, 54, 56, 58, 60, 62, 64, 66}, // Tier 1
    {36, 36, 42, 48, 54, 58, 62, 66, 70, 74, 78, 82, 86}, // Tier 2
    {40, 40, 48, 56, 62, 68, 74, 80, 85, 90, 95, 100, 104} // Tier 3
};

static const int g_MobMinSize[3][13] = {
    { 8,  8,  9, 10, 10, 11, 12, 13, 14, 15, 16, 17, 18}, // Tier 1
    { 9,  9, 10, 11, 12, 14, 15, 17, 18, 19, 20, 21, 22}, // Tier 2
    {10, 10, 12, 14, 16, 18, 19, 21, 22, 24, 25, 27, 28}  // Tier 3
};

static const int g_MobMaxSize[3][13] = {
    {18, 18, 22, 26, 30, 32, 33, 35, 36, 38, 39, 41, 42}, // Tier 1
    {20, 20, 24, 28, 32, 35, 37, 40, 42, 44, 46, 48, 50}, // Tier 2
    {24, 24, 28, 32, 36, 40, 43, 47, 50, 53, 56, 59, 62}  // Tier 3
};

public void OnPluginStart() {
    g_hEnable = CreateConVar("usb_horde_scale_enable", "1", "Scale common zombie counts by survivor count (0=off, 1=on)", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_hTier = CreateConVar("usb_horde_tier", "2", "Difficulty tier for dynamic horde scaling (1=Vua tay, 2=Kho cang, 3=Dia nguc)", FCVAR_NOTIFY, true, 1.0, true, 3.0);

    g_hCommonLimit = FindConVar("z_common_limit");
    g_hMegaMobSize = FindConVar("z_mega_mob_size");
    g_hMobMinSize = FindConVar("z_mob_spawn_min_size");
    g_hMobMaxSize = FindConVar("z_mob_spawn_max_size");

    g_hEnable.AddChangeHook(OnSettingChanged);
    g_hTier.AddChangeHook(OnSettingChanged);

    HookEvent("round_start", Event_ApplyDelayed, EventHookMode_PostNoCopy);
    HookEvent("player_team", Event_ApplyDelayed, EventHookMode_PostNoCopy);
    HookEvent("player_disconnect", Event_ApplyDelayed, EventHookMode_PostNoCopy);

    AutoExecConfig(true, "usb_dynamic_horde");
}

public void OnMapStart() {
    if (g_hTimer == null) {
        g_hTimer = CreateTimer(2.0, Timer_SyncHorde, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
    }
    ApplyHordeScaling();
}

public void OnMapEnd() {
    g_hTimer = null;
}

public void OnConfigsExecuted() {
    ApplyHordeScaling();
}

public void OnSettingChanged(ConVar convar, const char[] oldValue, const char[] newValue) {
    ApplyHordeScaling();
}

public void Event_ApplyDelayed(Event event, const char[] name, bool dontBroadcast) {
    RequestFrame(Frame_ApplyHorde);
}

public void Frame_ApplyHorde() {
    ApplyHordeScaling();
}

public Action Timer_SyncHorde(Handle timer) {
    ApplyHordeScaling();
    return Plugin_Continue;
}

int CountSurvivors() {
    int count = 0;
    for (int i = 1; i <= MaxClients; i++) {
        if (IsClientInGame(i) && GetClientTeam(i) == 2) {
            count++;
        }
    }
    if (count < 1) count = 1;
    if (count > 12) count = 12;
    return count;
}

void SetConVarIfChanged(ConVar cvar, int value) {
    if (cvar != null && cvar.IntValue != value) {
        cvar.IntValue = value;
    }
}

void ApplyHordeScaling() {
    if (g_hEnable == null || !g_hEnable.BoolValue) {
        return;
    }
    int tier = (g_hTier != null) ? g_hTier.IntValue : 2;
    if (tier < 1) tier = 1;
    if (tier > 3) tier = 3;

    int idx = tier - 1;
    int n = CountSurvivors();

    SetConVarIfChanged(g_hCommonLimit, g_CommonLimit[idx][n]);
    SetConVarIfChanged(g_hMegaMobSize, g_MegaMobSize[idx][n]);
    SetConVarIfChanged(g_hMobMinSize, g_MobMinSize[idx][n]);
    SetConVarIfChanged(g_hMobMaxSize, g_MobMaxSize[idx][n]);
}
