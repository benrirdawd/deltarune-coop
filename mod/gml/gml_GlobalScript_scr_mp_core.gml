// DELTARUNE Multiplayer - core: init, players, config, per-frame entry points, dispatch.

function mp_init()
{
    if (variable_global_exists("mp_inited"))
        return;
    global.mp_inited = 1;
    global.mp_version = 17;
    global.mp_build = 22;   // the release's build number (DeltaruneOnline-v<N>.zip): raise it with each release
    global.mp_chapter = __CHAPTER__;
    global.mp_frame = 0;
    mp_filelog_init();
    global.mp_notes = ds_list_create();
    global.mp_note_time = ds_list_create();
    global.mp_pconn = array_create(8, 0);
    global.mp_pname = array_create(8, "");
    global.mp_pchar = array_create(8, 1);
    global.mp_pnone = array_create(8, 0);   // no hero of their own (F9 > Play as: their hero pressed again)
    global.mp_pextra = array_create(8, 0);  // extra heroes they play in battle when nobody has them as their own (bit c)
    global.mp_ppick = array_create(8, 0);   // when they picked their character (host's count): first comes first
    global.mp_pick_n = 0;
    global.mp_plast = array_create(8, 0);
    global.mp_proom = array_create(8, -1);
    global.mp_px = array_create(8, 0);
    global.mp_py = array_create(8, 0);
    global.mp_pspr = array_create(8, -1);
    global.mp_pimg = array_create(8, 0);
    global.mp_pxs = array_create(8, 1);
    global.mp_pys = array_create(8, 1);
    global.mp_pstate = array_create(8, 0);
    global.mp_pvis = array_create(8, 0);
    global.mp_pghost = array_create(8, -4);
    global.mp_ppostime = array_create(8, 0);
    global.mp_proom_t = array_create(8, 0);
    global.mp_ptalk = array_create(8, "");     // what they are reading with an NPC (talk bubble)
    global.mp_ptalk_t = array_create(8, 0);
    global.mp_pchat = array_create(8, "");     // their last quick message (F9 "Say"), shown in a bubble
    global.mp_pchat_t = array_create(8, -100000);   // when they last changed room (as I heard it)
    global.mp_pmg = array_create(8, "");       // the minigame they are playing ("" none)
    global.mp_pmg_t = array_create(8, 0);
    global.mp_pfoes = array_create(8, -1);     // the enemies of the fight they are in: [[sprite, xscale, yscale], ...]
    global.mp_pfoes_t = array_create(8, 0);
    global.mp_vote_v = array_create(8, -1);    // scene choice votes (mp_vote_*)
    global.mp_vote_vt = array_create(8, 0);
    global.mp_vote_c = array_create(8, -1);    // where their cursor is
    global.mp_vote_ct = array_create(8, 0);
    global.mp_vote_pass = false;
    global.mp_mg = "";                         // mine
    global.mp_mg_sent_t = 0;
    global.mp_mg_list = -1;
    global.mp_pix = array_create(8, 0);
    global.mp_piy = array_create(8, 0);
    mp_net_init();
    mp_config_load();
    mp_world_init();
    mp_sync_init();
    mp_mirror_init();
    mp_voice_init();
    mp_group_init();
    mp_timing_init();
    mp_battle_init();
    mp_ui_init();
    mp_spec_init();
    global.mp_go_sent = 0;
    global.mp_go_remote = 0;
    global.mp_resumed = 0;
    global.mp_resume_code = "";
    global.mp_paddr = array_create(8, "");
    global.mp_migrate_pid = -1;
    global.mp_migrate_name = "";
    global.mp_migrate_ip = "";
    global.mp_migrate_port = 0;
    global.mp_migrate_steam = "";
    global.mp_migrate_me = false;
    global.mp_migrate_offer = 0;
    global.mp_migrate_to = "";
    global.mp_migrate_via_steam = false;
    global.mp_sess_steam = "";        // (client) the session's Steam code, "" if it isn't on Steam
    global.mp_sess_mig = 0;           // (client) how many times the session changed host
    global.mp_mig = 0;                // (host) the same, for my session
    global.mp_mig_next = 0;           // the count the next session I host starts with
    global.mp_resume_done = 0;
    mp_parse_cmdline();
    mp_resume_load();
    exception_unhandled_handler(mp_on_crash);
}

// Unhandled error anywhere in the game: log it (tests look for [MPCRASH]), keep a copy in
// multiplayer_crash.txt next to the saves, and show it like GameMaker would.
function mp_on_crash(ex)
{
    var txt = "";
    if (is_struct(ex))
    {
        txt = string(ex.longMessage);
        if (variable_struct_exists(ex, "stacktrace"))
            txt += "\nstack: " + string(ex.stacktrace);
    }
    else
    {
        txt = string(ex);
    }
    var where = "chapter " + string(global.mp_chapter) + ", room " + room_get_name(room);
    if (variable_global_exists("plot"))
        where += ", plot " + string(global.plot);
    if (variable_global_exists("mp_sstate"))
        where += ", sync " + string(global.mp_sstate) + ", interact " + string(global.interact) + ", players " + string(mp_player_count());
    if (variable_global_exists("hp") && variable_global_exists("char") && variable_global_exists("charcantarget"))
        where += ", party " + string(global.char[0]) + string(global.char[1]) + string(global.char[2]) + " hp " + string(global.hp[1]) + "/" + string(global.hp[2]) + "/" + string(global.hp[3]) + " cantarget " + string(global.charcantarget[0]) + string(global.charcantarget[1]) + string(global.charcantarget[2]);
    show_debug_message("[MPCRASH] " + where + " | " + string_replace_all(txt, "\n", " | "));
    var f = file_text_open_write("multiplayer_crash.txt");
    file_text_write_string(f, where + "\n" + txt);
    file_text_close(f);
    if (global.mp_test == "")
        show_message("DELTARUNE crashed (" + where + "). Details were saved to multiplayer_crash.txt.\n\n" + txt);
    return 0;
}

function mp_on()
{
    return global.mp_role != 0 && global.mp_linkstate == 3;
}

function mp_players_clear()
{
    for (var i = 0; i < 8; i++)
    {
        global.mp_pconn[i] = 0;
        global.mp_pname[i] = "";
        global.mp_proom[i] = -1;
        global.mp_pstate[i] = 0;
        global.mp_pvis[i] = 0;
    }
    mp_ghosts_clear();
}

// Host: a player (re)picked their character, or joined with it: they go to the back of the line
// for it. Whoever of the players with the same character picked it first plays it in fights; the
// others watch them and take over, first come first, when that player changes character or leaves.
function mp_pick_note(pid, chr)
{
    if (global.mp_role != 1)
        return;
    if (global.mp_pconn[pid] && global.mp_pchar[pid] == chr && global.mp_ppick[pid] > 0)
        return;
    global.mp_pick_n += 1;
    global.mp_ppick[pid] = global.mp_pick_n;
}

// Does player i have character c as their own hero (not "no hero")?
function mp_char_own(i, c)
{
    return global.mp_pchar[i] == c && !global.mp_pnone[i];
}

// Did player i take character c as an extra hero (F9 > Play as)?
function mp_char_extra(i, c)
{
    return c >= 1 && c <= 7 && ((global.mp_pextra[i] >> c) & 1) != 0;
}

// The player who plays character c, or -1: of those who have it as their own hero, the first to
// pick it; with none, of those who took it as an extra hero, the first to pick.
function mp_char_controller(c)
{
    var best = -1;
    for (var i = 0; i < 8; i++)
    {
        if (global.mp_pconn[i] && mp_char_own(i, c) && (best < 0 || global.mp_ppick[i] < global.mp_ppick[best]))
            best = i;
    }
    if (best >= 0)
        return best;
    for (var i2 = 0; i2 < 8; i2++)
    {
        if (global.mp_pconn[i2] && mp_char_extra(i2, c) && (best < 0 || global.mp_ppick[i2] < global.mp_ppick[best]))
            best = i2;
    }
    return best;
}

// The character whose SOUL colour player i has in battle: their own hero, or with no hero of their
// own the first extra hero they play.
function mp_soul_char(i)
{
    if (!global.mp_pnone[i])
        return global.mp_pchar[i];
    for (var c = 1; c <= 7; c++)
    {
        if (mp_char_extra(i, c))
            return c;
    }
    return global.mp_pchar[i];
}

function mp_player_set(pid, conn, name, chr)
{
    if (conn)
        mp_pick_note(pid, chr);
    global.mp_pconn[pid] = conn;
    global.mp_pname[pid] = name;
    global.mp_pchar[pid] = chr;
    if (pid == global.mp_myid && conn)
    {
        global.mp_pnone[pid] = global.mp_cfg_none;
        global.mp_pextra[pid] = global.mp_cfg_extra;
    }
    if (!conn)
    {
        global.mp_pnone[pid] = 0;
        global.mp_pextra[pid] = 0;
        global.mp_proom[pid] = -1;
        global.mp_pstate[pid] = 0;
        mp_ghost_remove(pid);
        if (variable_global_exists("mp_hp_rseq"))
            global.mp_hp_rseq[pid] = -1;
    }
}

function mp_unique_name(nm, pid)
{
    nm = string_copy(nm, 1, 12);
    if (nm == "")
        nm = "Player";
    var base = nm;
    var n = 2;
    var clash = true;
    while (clash)
    {
        clash = false;
        for (var i = 0; i < 8; i++)
        {
            if (i != pid && global.mp_pconn[i] && global.mp_pname[i] == nm)
                clash = true;
        }
        if (clash)
        {
            nm = base + string(n);
            n++;
        }
    }
    return nm;
}

function mp_send_pinfo(pid)
{
    mp_begin(3);
    mp_wu8(pid);
    mp_wu8(global.mp_pconn[pid]);
    mp_wstr(global.mp_pname[pid]);
    mp_wu8(global.mp_pchar[pid]);
    mp_wu16(min(global.mp_ppick[pid], 65535));
    mp_wu8(global.mp_pnone[pid]);
    mp_wu8(global.mp_pextra[pid]);
    mp_send();
}

function mp_player_count()
{
    var n = 0;
    for (var i = 0; i < 8; i++)
    {
        if (global.mp_pconn[i])
            n++;
    }
    return n;
}

function mp_char_name(c)
{
    switch (c)
    {
        case 1:
            return "Kris";
        case 2:
            return "Susie";
        case 3:
            return "Ralsei";
        case 4:
            return "Noelle";
    }
    return "?";
}

function mp_char_prefix(c)
{
    switch (c)
    {
        case 1:
            return "kris";
        case 2:
            return "susie";
        case 3:
            return "ralsei";
        case 4:
            return "noelle";
    }
    return "kris";
}

function mp_char_color(c)
{
    switch (c)
    {
        case 1:
            return make_color_rgb(0, 162, 232);
        case 2:
            return make_color_rgb(234, 121, 200);
        case 3:
            return make_color_rgb(181, 230, 29);
        case 4:
            return make_color_rgb(255, 238, 112);
    }
    return c_white;
}

// Characters a player can pick in this chapter.
function mp_char_max()
{
    if (global.mp_chapter >= 2)
        return 4;
    return 3;
}

function mp_notify(text)
{
    mp_log("[note] " + text);
    // (Notes are one line each: a long one is split at spaces so it stays on screen.)
    var rest = text;
    while (string_length(rest) > 68)
    {
        var cut = 68;
        while (cut > 30 && string_char_at(rest, cut) != " ")
            cut -= 1;
        if (cut <= 30)
            cut = 68;
        ds_list_add(global.mp_notes, string_copy(rest, 1, cut));
        ds_list_add(global.mp_note_time, current_time);
        rest = "  " + string_delete(rest, 1, cut);
    }
    ds_list_add(global.mp_notes, rest);
    ds_list_add(global.mp_note_time, current_time);
    while (ds_list_size(global.mp_notes) > 5)
    {
        ds_list_delete(global.mp_notes, 0);
        ds_list_delete(global.mp_note_time, 0);
    }
    show_debug_message("[MP] " + text);
}

// ---------------------------------------------------------------- config

function mp_config_load()
{
    ini_open("multiplayer.ini");
    global.mp_cfg_name = ini_read_string("player", "name", "Player");
    global.mp_cfg_char = ini_read_real("player", "char", 1);
    global.mp_cfg_none = ini_read_real("player", "nohero", 0);
    global.mp_cfg_extra = ini_read_real("player", "extraheroes", 0);
    global.mp_cfg_ip = ini_read_string("net", "ip", "127.0.0.1");
    global.mp_cfg_port = ini_read_real("net", "port", 26510);
    global.mp_cfg_open = ini_read_real("game", "exp_openworld", 0);
    global.mp_cfg_noai = ini_read_real("game", "exp_playersonly", 0);
    global.mp_cfg_rooms = ini_read_real("game", "exp_rooms", 0);
    global.mp_cfg_vote = ini_read_real("game", "votechoices", 0);
    global.mp_cfg_hud = ini_read_real("ui", "playerlist", 1);
    global.mp_cfg_tags = ini_read_real("ui", "nametags", 1);
    global.mp_cfg_souls = ini_read_real("ui", "souls", 1);
    global.mp_cfg_vmode = ini_read_real("voice", "mode", 1);
    global.mp_cfg_vmic = ini_read_real("voice", "mic", 0);
    global.mp_cfg_vvol = ini_read_real("voice", "volume", 100);
    global.mp_cfg_vmicvol = ini_read_real("voice", "micvolume", 100);
    global.mp_cfg_vrange = ini_read_real("voice", "range", 1);
    global.mp_cfg_vkey = ini_read_real("voice", "key", ord("V"));
    global.mp_cfg_vsens = ini_read_real("voice", "sensitivity", 1);
    ini_close();
    global.mp_cfg_char = clamp(global.mp_cfg_char, 1, mp_char_max());
}

function mp_config_save()
{
    ini_open("multiplayer.ini");
    ini_write_string("player", "name", global.mp_cfg_name);
    ini_write_real("player", "char", global.mp_cfg_char);
    ini_write_real("player", "nohero", global.mp_cfg_none);
    ini_write_real("player", "extraheroes", global.mp_cfg_extra);
    ini_write_string("net", "ip", global.mp_cfg_ip);
    ini_write_real("net", "port", global.mp_cfg_port);
    ini_write_real("game", "exp_openworld", global.mp_cfg_open);
    ini_write_real("game", "exp_playersonly", global.mp_cfg_noai);
    ini_write_real("game", "exp_rooms", global.mp_cfg_rooms);
    ini_write_real("game", "votechoices", global.mp_cfg_vote);
    ini_write_real("ui", "playerlist", global.mp_cfg_hud);
    ini_write_real("ui", "nametags", global.mp_cfg_tags);
    ini_write_real("ui", "souls", global.mp_cfg_souls);
    ini_write_real("voice", "mode", global.mp_cfg_vmode);
    ini_write_real("voice", "mic", global.mp_cfg_vmic);
    ini_write_real("voice", "volume", global.mp_cfg_vvol);
    ini_write_real("voice", "micvolume", global.mp_cfg_vmicvol);
    ini_write_real("voice", "range", global.mp_cfg_vrange);
    ini_write_real("voice", "key", global.mp_cfg_vkey);
    ini_write_real("voice", "sensitivity", global.mp_cfg_vsens);
    ini_close();
}

// A running session is remembered in the ini so the next chapter (a separate game process)
// can pick it up again: the host hosts again, the others join again (they keep retrying).
function mp_resume_save()
{
    if (!mp_on())
        return;
    ini_open("multiplayer.ini");
    ini_write_real("resume", "role", global.mp_role);
    ini_write_string("resume", "ip", global.mp_role == 2 ? global.mp_join_ip : "");
    ini_write_real("resume", "port", global.mp_role == 2 ? global.mp_join_port : global.mp_cfg_port);
    ini_write_real("resume", "chapter", global.mp_chapter);
    ini_write_string("resume", "time", string_format(date_current_datetime(), 8, 8));
    // On Steam: the lobby's code (the host opens a lobby with the same code again, the others look
    // for it).
    var code = "";
    if (mp_steam_on())
        code = global.mp_role == 1 ? global.mp_steam_code : global.mp_steam_joined;
    ini_write_string("resume", "steam", (global.mp_role == 1 || global.mp_join_ip == "steam") ? code : "");
    ini_close();
}

function mp_resume_clear()
{
    ini_open("multiplayer.ini");
    ini_write_real("resume", "role", 0);
    ini_close();
}

// At start-up: a session from another chapter, left a moment ago, is continued.
function mp_resume_load()
{
    if (global.mp_auto != "" || global.mp_test != "")
        return;
    ini_open("multiplayer.ini");
    var role = ini_read_real("resume", "role", 0);
    var ip = ini_read_string("resume", "ip", "");
    var port = ini_read_real("resume", "port", 26510);
    var ch = ini_read_real("resume", "chapter", 0);
    var t = real(ini_read_string("resume", "time", "0"));
    var steam = ini_read_string("resume", "steam", "");
    ini_close();
    if (role == 0 || ch == global.mp_chapter || ch == 0)
        return;
    if (abs(date_current_datetime() - t) > (15 / 1440))
        return;
    if (steam != "")
    {
        global.mp_auto = role == 1 ? "steamhost" : "steamjoin";
        global.mp_resume_code = steam;
        global.mp_cfg_port = port;
    }
    else if (role == 1)
    {
        global.mp_auto = "host";
        global.mp_cfg_port = port;
    }
    else if (ip != "")
    {
        global.mp_auto = "join";
        global.mp_cfg_ip = ip;
        global.mp_cfg_port = port;
    }
    else
        return;
    global.mp_resumed = 1;
}

// Command line: -mpname <n> -mpchar <1-4> -mpport <p> -mphost | -mpjoin <ip[:port]> | -mptest <cmd>
function mp_parse_cmdline()
{
    global.mp_auto = "";
    global.mp_test = "";
    var n = parameter_count();
    for (var i = 0; i < n; i++)
    {
        var p = parameter_string(i);
        var v = "";
        if ((i + 1) < n)
            v = parameter_string(i + 1);
        if (p == "-mpname")
            global.mp_cfg_name = v;
        if (p == "-mpchar")
            global.mp_cfg_char = clamp(real(v), 1, mp_char_max());
        if (p == "-mpport")
            global.mp_cfg_port = real(v);
        if (p == "-mphost")
            global.mp_auto = "host";
        if (p == "-mpjoin")
        {
            global.mp_auto = "join";
            var c = string_pos(":", v);
            if (c > 0)
            {
                global.mp_cfg_ip = string_copy(v, 1, c - 1);
                global.mp_cfg_port = real(string_delete(v, 1, c));
            }
            else
            {
                global.mp_cfg_ip = v;
            }
        }
        if (p == "-mptest")
            global.mp_test = v;
    }
    // (Tests with several clients, which all get the same tokens: "P3/<token>" is only P3's.)
    if (global.mp_test != "" && string_pos("/", global.mp_test) > 0)
    {
        var parts = string_split(global.mp_test, ",");
        var kept = "";
        for (var t = 0; t < array_length(parts); t++)
        {
            var tk = parts[t];
            var sl = string_pos("/", tk);
            // (A '/' after a ':' is part of a value, e.g. useseq's list.)
            if (sl > 0 && (string_pos(":", tk) == 0 || string_pos(":", tk) > sl))
            {
                if (string_copy(tk, 1, sl - 1) != global.mp_cfg_name)
                    continue;
                tk = string_delete(tk, 1, sl);
            }
            kept += (kept == "" ? "" : ",") + tk;
        }
        global.mp_test = kept;
    }
    // fakever:<network>:<build>: pretend to be another version (version check tests).
    if (global.mp_test != "" && string_pos("fakever:", global.mp_test) > 0)
    {
        var fvs = string_split(string_copy(global.mp_test, string_pos("fakever:", global.mp_test) + 8, 20) + ",", ",");
        var fp = string_split(fvs[0] + ":", ":");
        global.mp_version = real(fp[0]);
        if (fp[1] != "")
            global.mp_build = real(fp[1]);
    }
}

// ---------------------------------------------------------------- session lifecycle

function mp_on_session_start()
{
    mp_vars_reset_shadow();
    mp_sync_reset();
    mp_battle_reset();
    mp_battle_clear_buffers();
    global.mp_pos_force = 1;
    mp_notify("Press F9 for the menu, controls and settings.");
}

function mp_on_session_end()
{
    mp_ghosts_clear();
    mp_sync_release_all();
    mp_battle_reset();
    mp_party_restore();
    mp_gid_clear();
    global.mp_wipe = 0;
    global.mp_enc_waiting = 0;
}

// ---------------------------------------------------------------- dispatch

function mp_handle(type, sender, b, sock, endpos)
{
    if (mp_handle_link(type, sender, b, sock, endpos))
        return;
    if (type == 3) // PINFO
    {
        var pid = buffer_read(b, buffer_u8);
        var conn = buffer_read(b, buffer_u8);
        var nm = buffer_read(b, buffer_string);
        var chr = buffer_read(b, buffer_u8);
        var pick = buffer_read(b, buffer_u16);
        var pnone = buffer_read(b, buffer_u8);
        var pextra = buffer_read(b, buffer_u8);
        if (global.mp_role == 1 && sender != 0)
        {
            // A client may only change its own character.
            if (pid != sender)
                return;
            mp_pick_note(pid, chr);
            global.mp_pchar[pid] = chr;
            global.mp_pnone[pid] = pnone;
            global.mp_pextra[pid] = pextra;
            mp_send_pinfo(pid);
            return;
        }
        var was = global.mp_pconn[pid];
        if (pid == global.mp_myid && global.mp_role == 2)
        {
            // (My own pick order counts too: who plays a shared character is decided in every game.)
            global.mp_pname[pid] = nm;
            global.mp_ppick[pid] = pick;
            return;
        }
        mp_player_set(pid, conn, nm, chr);
        global.mp_ppick[pid] = pick;
        if (conn)
        {
            global.mp_pnone[pid] = pnone;
            global.mp_pextra[pid] = pextra;
        }
        // Someone new (or me, just joined): my position goes out often for a moment (mp_send_pos).
        if (!was && conn)
            global.mp_pos_fast_until = current_time + 3000;
        // (Players already in the session when we joined arrive right after WELCOME: no pop-up.)
        if (!was && conn && pid != global.mp_myid && global.mp_role == 2 && global.mp_linkstate == 3 && (current_time - global.mp_welcome_time) > 2000)
            mp_notify(nm + " joined!");
        if (was && !conn)
            mp_notify(nm + " left.");
        return;
    }
    if (type == 10)
    {
        mp_recv_pos(sender, b);
        return;
    }
    if (type == 20)
    {
        mp_vars_recv(sender, b);
        return;
    }
    if (type >= 22 && type <= 25)
    {
        mp_inv_recv(type, sender, b);
        return;
    }
    if (type == 67 || type == 68) // the host's state fingerprint / a client asking for a repair
    {
        mp_digest_recv(sender, type, b, sock);
        return;
    }
    if (type == 21) // a client reloaded and wants the shared state again
    {
        if (global.mp_role == 1)
            mp_vars_send_full(sock);
        return;
    }
    if (type == 57) // a player's vote (or cursor) on a scene choice
    {
        var vv = buffer_read(b, buffer_s8);
        var vfinal = buffer_read(b, buffer_u8);
        if (sender < 8)
            mp_vote_recv(sender, vv, vfinal);
        return;
    }
    if (type == 86) // Chapter 3's Shadow Mantle: a player's hits so far (scr_mp_board: mp_sm_recv)
    {
        mp_sm_recv(sender, b, endpos);
        return;
    }
    if (type == 85) // a map ping (F5, scr_mp_ui: mp_ping_recv)
    {
        mp_ping_recv(sender, b);
        return;
    }
    if (type == 84) // a quick message (F9 "Say", scr_mp_ui: mp_chat_recv)
    {
        mp_chat_recv(sender, b);
        return;
    }
    if (type == 83) // a counter flag went up (scr_mp_world: mp_recv_counter)
    {
        mp_recv_counter(b);
        return;
    }
    if (type == 90) // the room's layers in the cutscene I watch (scr_mp_mirror)
    {
        mp_mirror_layers_recv(sender, b);
        return;
    }
    if (type == 91) // the backdrop objects of the cutscene I watch (scr_mp_mirror)
    {
        mp_mirror_keep_recv(sender, b);
        return;
    }
    if (type == 89) // a shape puzzle piece a friend steers (scr_mp_shape)
    {
        mp_shape_recv(sender, b);
        return;
    }
    if (type == 88) // a band part's score in Chapter 3's rhythm game (scr_mp_rhythm)
    {
        mp_rhythm_recv(sender, b);
        return;
    }
    if (type == 87) // the enemies of the fight a player is in (drawn in front of them on the map)
    {
        mp_foes_recv(sender, b);
        return;
    }
    if (type == 69) // the minigame a player is playing
    {
        var mg = buffer_read(b, buffer_string);
        if (sender < 8)
        {
            global.mp_pmg[sender] = mg;
            global.mp_pmg_t[sender] = current_time;
        }
        return;
    }
    if ((type >= 30 && type < 40) || type == 65 || type == 66) // (65: the host's answer to a choice; 66: NPC talk)
    {
        mp_sync_recv(type, sender, b, endpos);
        return;
    }
    if (type >= 70 && type < 80) // cutscene mirror
    {
        mp_mirror_recv(type, sender, b);
        return;
    }
    if (type == 82) // someone chose CONTINUE on the Game Over screen
    {
        mp_gameover_recv(sender);
        return;
    }
    if (type == 81) // a puzzle switch someone pressed
    {
        mp_puz_switch_recv(sender, b);
        return;
    }
    if (type == 80) // a pushed puzzle block
    {
        mp_puz_recv(sender, b);
        return;
    }
    if (type == 92) // another player walked into a room: rooms together (scr_mp_world)
    {
        mp_rooms_together_recv(sender, b);
        return;
    }
    if (type == 61) // the host brings everyone over
    {
        mp_bring_recv(sender);
        return;
    }
    if (type >= 62 && type <= 64) // the host's shared-cutscene lock
    {
        mp_lock_recv(type, sender, b);
        return;
    }
    if (type == 60) // how far a player has read in a shared cutscene
    {
        mp_dlg_recv(sender, b);
        return;
    }
    if (type >= 40 && type < 60)
    {
        mp_battle_recv(type, sender, b);
        return;
    }
}

// ---------------------------------------------------------------- per-frame entry points

// Prepended to obj_time's Begin Step: undo last frame's input masking so the game's
// "just pressed" detection sees the real key state (otherwise held keys re-fire).
function mp_before_input()
{
    if (!variable_global_exists("mp_real_held"))
        return;
    for (var i = 0; i < 10; i++)
        global.input_held[i] = global.mp_real_held[i];
}

// Appended to obj_time's Begin Step, right after the game samples its input.
function mp_after_input()
{
    if (!variable_global_exists("mp_inited"))
        return;
    if (!variable_global_exists("mp_real_held"))
        global.mp_real_held = array_create(10, 0);
    for (var k = 0; k < 10; k++)
        global.mp_real_held[k] = global.input_held[k];
    global.mp_frame += 1;
    global.mp_room_frames += 1;
    mp_sm_tick();
    global.mp_fol_last = global.mp_fol_mask;
    global.mp_fol_mask = 0;
    mp_ui_input();
    mp_test_input();
    // (Tests with "party": connect once the test setup has put us in our room.)
    var test_wait = global.mp_test != "" && mp_test_has("party") && (!variable_global_exists("mp_test_state") || global.mp_test_state == 0 || global.mp_test_timer < 30);
    // (connectat:<frame>: a player who joins late, e.g. in the middle of the host's cutscene.)
    if (global.mp_test != "" && mp_test_has("connectat") && global.mp_frame < real(mp_test_arg("connectat")))
        test_wait = true;
    if (global.mp_auto != "" && !(global.mp_auto == "join" && test_wait))
    {
        if (global.mp_resumed)
            mp_notify("Continuing the multiplayer session in this chapter...");
        if (global.mp_auto == "host")
            mp_host_start(global.mp_cfg_port);
        else if (global.mp_auto == "steamhost")
        {
            mp_steam_globals();
            global.mp_steam_want = global.mp_resume_code;
            mp_steam_host();
        }
        else if (global.mp_auto == "steamjoin")
        {
            mp_steam_globals();
            // (The host's game may still be starting its chapter: look again for a while.)
            global.mp_steam_retries = 20;
            global.mp_steam_want_mig = 0;
            mp_steam_join_code(global.mp_resume_code);
        }
        else
        {
            global.mp_join_retries = 20;
            mp_join(global.mp_cfg_ip, global.mp_cfg_port);
        }
        global.mp_auto = "";
    }
    if (global.mp_role == 0 && global.mp_join_retry_at > 0 && current_time >= global.mp_join_retry_at)
    {
        global.mp_join_retry_at = 0;
        mp_join(global.mp_cfg_ip, global.mp_cfg_port);
    }
    // Steam (lobby search / join requests run before any session exists)
    mp_steam_tick();
    if (!mp_on())
        return;
    if (mp_timing_input())
    {
        mp_ui_block();
        return;
    }
    if (mp_join_input())
        mp_ui_block();
    if (mp_ohf_holding()) // (a one-hero fight's entry lines)
    {
        mp_ui_block();
        return;
    }
    mp_sync_input();
    mp_dlg_input();
    mp_battle_input();
}

// obj_mp_controller Step.
function mp_tick()
{
    // Cutscene catch-up speed never outlives following a cutscene (battles, menus, disconnects).
    if (variable_global_exists("mp_dlg_fast") && global.mp_dlg_fast && (!mp_on() || global.mp_sstate != 2 || mp_in_battle_scene()))
        mp_dlg_speed(false);
    if (global.mp_hold)
    {
        mp_net_tick();
        mp_enc_lead_tick();
        mp_leader_check();
        mp_hold_tick();
        // (Test self-checks go on while waiting to join a fight: a long wait is not a freeze.)
        if (global.mp_test != "" && mp_test_has("check") && (global.mp_frame mod 30) == 0)
            mp_test_check();
        return;
    }
    if (global.mp_test != "")
        mp_test_tick();
    if (global.mp_role == 0)
        return;
    mp_net_tick();
    if (!mp_on())
        return;
    mp_enc_lead_tick();
    mp_leader_check();
    mp_rtt_share_tick();
    if ((global.mp_frame mod 600) == 5 || !global.mp_resume_done)
    {
        global.mp_resume_done = 1;
        mp_resume_save();
    }
    mp_sync_tick();
    mp_battle_tick();
    mp_soul_tick();
    mp_music_clock_tick();
    mp_world_tick();
}

// obj_mp_controller End Step.
function mp_end_tick()
{
    // A frame that took far longer than it should (the game runs at 30 a second): what was going on.
    if (delta_time > 150000 && global.mp_frame > 90)
        mp_log("hitch " + string(round(delta_time / 1000)) + " ms: room=" + room_get_name(room) + " interact=" + string(global.interact) + " sync=" + string(global.mp_sstate) + " battle=" + string(mp_in_battle_scene()) + " mic=" + string(global.mp_v_rec) + " players=" + string(mp_player_count()));
    if ((global.mp_frame mod 300) == 0)
        mp_filelog_flush();
    mp_swap_fade_tick();
    mp_cs_end_fade_tick();
    mp_voice_tick();
    if (global.mp_role == 0)
        return;
    if (mp_on() && !global.mp_hold)
        mp_ghosts_update();
    mp_chaos_tick();
    mp_flush();
}

// WASD as the arrow keys: true when the letter for the game's input i (0 down, 1 right, 2 up,
// 3 left) is held. Called next to the game's own key check (core.hook), so held / pressed /
// released all work as with the arrows. Not while typing in the F9 menu, nor for a letter that
// is the push-to-talk key.
function mp_wasd(i)
{
    if (i < 0 || i > 3)
        return false;
    if (variable_global_exists("mp_ui_edit") && global.mp_ui_edit >= 0)
        return false;
    var k = ord("S");
    switch (i)
    {
        case 1: k = ord("D"); break;
        case 2: k = ord("W"); break;
        case 3: k = ord("A"); break;
    }
    if (variable_global_exists("mp_cfg_vkey") && global.mp_cfg_vkey == k)
        return false;
    if (variable_global_exists("kbdBlocked") && global.kbdBlocked)
        return false;
    return keyboard_check(k);
}
