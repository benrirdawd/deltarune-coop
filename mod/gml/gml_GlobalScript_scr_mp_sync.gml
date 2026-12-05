// DELTARUNE Multiplayer - shared events: cutscenes and battles pull every player together.
//
// sstate: 0 free roam
//         1 leading   - a cutscene started in my game; others were pulled to me
//         2 following - pulled, and the same cutscene started in my game
//         3 waiting   - pulled, arrived, waiting for the cutscene to trigger here
//         4 watching  - pulled, but the cutscene did not trigger here; frozen until it ends

function mp_sync_init()
{
    mp_lock_init();
    global.mp_sstate = 0;
    global.mp_slead = -1;
    global.mp_sseq = 0;
    global.mp_prev_interact = 0;
    global.mp_local_dlg = 0;
    global.mp_lastz = -100;
    global.mp_classify = 0;
    global.mp_pre_z = 0;
    global.mp_free_master = -1;
    global.mp_free_actors = 0;
    global.mp_free_vis = 1;
    global.mp_solo_scene = 0;
    global.mp_lead_mask = 0;
    global.mp_idle = 0;
    global.mp_wait = 0;
    global.mp_lead_done = 0;
    global.mp_pull = -1;          // deferred pull: [kind, from, room, x, y, enc, plot, age]
    global.mp_battle_seen = 0;
    global.mp_battle_pulled = 0;
    global.mp_warp_mus = -1;
    global.mp_mus_pending = -1;
    global.mp_mus_until = 0;
    global.mp_mus_sent = "";
    global.mp_pmus = array_create(8, "");
    global.mp_pmus_vol = array_create(8, 1);
    global.mp_pmus_pitch = array_create(8, 1);
    global.mp_mus_from = -1;    // whose song I'm playing (mp_music_follow), until my own starts
    global.mp_ms_new = 0;
    global.mp_ms_song = "";
    global.mp_ms_pos = 0;
    global.mp_ms_room = -1;
    global.mp_ms_battle = 0;
    global.mp_ms_time = 0;
    global.mp_ms_mismatch = 0;
    global.mp_ms_samples = 0;
    global.mp_hist_x = array_create(16, 0);
    global.mp_hist_y = array_create(16, 0);
    global.mp_hist_i = 0;
    global.mp_pre_room = -1;
    global.mp_pre_x = 0;
    global.mp_pre_y = 0;
    global.mp_pre_plot = 0;
    global.mp_pre_party = [1, 0, 0];
    global.mp_pull_party = -1;
    global.mp_calm_party = [1, 0, 0];
    global.mp_party_prepull = -1;
    global.mp_calm_dz = 0;
    global.mp_calm_room = -1;
    global.mp_room_plot = 0;
    global.mp_gameover = 0;
    global.mp_scenes_killed = 0;
    global.mp_postbattle = 0;
    global.mp_postbattle_waits = 0;
    global.mp_noclip = 0;
    global.mp_ui_plot = 0;
    global.mp_goto_blocked = -99999;
    global.mp_goto_timer = 0;
    global.mp_goto_waits = 0;
    global.mp_ch1ev_frame = -99;
    global.mp_ch1ev_value = false;
    global.mp_ch1ev_active = false;
    global.mp_hp_val = -1;
    global.mp_hp_t = 0;
    global.mp_hp_taking = false;
    global.mp_hp_late_until = 0;
    global.mp_talk_sent = "";
    global.mp_talk_sent_t = 0;
    global.mp_hp_sent_t = -99999;
    global.mp_plot_remote = -1;
    global.mp_pre_master = -1;
    global.mp_dlg_n = 0;            // text boxes I've read in this shared cutscene
    global.mp_dlg_key = -1;         // whose cutscene that is (its leader)
    global.mp_dlg_sent = -1;
    global.mp_dlg_sent_t = 0;
    global.mp_dlg_wait_f = 0;       // frames my finished box has been waiting
    global.mp_dlg_block_since = 0;
    global.mp_dlg_pre = 0;          // boxes read in a cutscene before it was shared
    global.mp_dlg_fast = false;     // running at double speed to catch up with the leader
    global.mp_dlg_base_fps = 30;
    global.mp_pdlg_key = array_create(8, -1);
    global.mp_pdlg_n = array_create(8, 0);
    global.mp_pdlg_ready = array_create(8, 0);  // their current box has finished typing
    global.mp_pdlg_skip = array_create(8, 0);   // they hold X on their current box: type it out at once
    global.mp_dlg_skip = 0;
    global.mp_dlg_battle_wait = "";
    global.mp_dlg_lead_t = 0;
    global.mp_end_fade = -1;
    global.mp_end_fade_a = 0;
    global.mp_dlg_skip_sent = 0;
    global.mp_dlg_skip_n = -1;
    global.mp_dlg_skip_log = -1;
    global.mp_dlg_ready = 0;
    global.mp_dlg_ready_sent = -1;
    global.mp_pdlg_t = array_create(8, -99999);
    global.mp_pre_actors = 0;
    global.mp_last_cs_room = -1;  // the last cutscene that played in my game: room,
    global.mp_last_cs_plot = -1;  // story progress when it started,
    global.mp_last_cs_end = -100000;  // and when it was last running
    global.mp_last_cs_x = -99999;     // (and where it started)
    global.mp_last_cs_y = -99999;
    global.mp_last_cs_t = -100000;    // (and when)
    global.mp_cs_part_room = -1;      // scenes (mine or watched) since I came into this room:
    global.mp_cs_part = 0;            // their count,
    global.mp_last_cs_part = 0;       // and the number of the last one
    global.mp_pre_part = 0;
    global.mp_pre_vis = 1;
    global.mp_pre_mx = 0;
    global.mp_pre_my = 0;
    global.mp_pre_entry = 0;
    global.mp_pre_dz = 0;
    global.mp_calm_plot = 0;
    global.mp_room_frames = 0;
    global.mp_room_calm = 0;
    global.mp_warp_reenter = 0;
    global.mp_warp_pending = 0;
    global.mp_warp_room = -1;
    global.mp_warp_x = 0;
    global.mp_warp_y = 0;
    global.mp_warp_action = 0;
    global.mp_choice_seq = 0;
    global.mp_choices = ds_map_create();
    global.mp_lead_text = "";     // dialogue the leader last sent
    global.mp_lead_free = 0;      // frames the leader has been out of any cutscene
    global.mp_lead_free_t = 0;
    global.mp_watch_text = "";    // dialogue shown to frozen spectators
}

function mp_sync_reset()
{
    mp_lock_reset();
    global.mp_sstate = 0;
    global.mp_slead = -1;
    global.mp_pull = -1;
    global.mp_classify = 0;
    global.mp_solo_scene = 0;
    global.mp_lead_mask = 0;
    global.mp_battle_pulled = 0;
    ds_map_clear(global.mp_choices);
    if (variable_global_exists("plot"))
        global.mp_calm_plot = global.plot;
}

function mp_sync_release_all()
{
    if (global.mp_sstate == 4 || global.mp_sstate == 3)
        global.interact = 0;
    global.mp_sstate = 0;
}

function mp_in_battle_scene()
{
    return global.mp_hold || instance_exists(obj_battlecontroller) || instance_exists(obj_encounterbasic);
}

// Called from mp_after_input: spectators must not move.
function mp_sync_input()
{
    mp_spec_input();
    if (mp_host_picks_here() || mp_vote_active())
        return;
    if (global.mp_sstate == 5 || global.mp_sstate == 4 || global.mp_sstate == 3 || (global.mp_sstate == 2 && instance_exists(obj_choicer_neo)))
    {
        // (Watching a copy of the leader's scene: Z / Enter still turn the page and X still
        // speeds the text, for everyone, mp_dlg_input. Choices stay the leader's.)
        var keep_text = global.mp_sstate == 5 && !instance_exists(obj_choicer_neo);
        for (var i = 0; i < 10; i++)
        {
            if (keep_text && (i == 4 || i == 5 || i == 7))
                continue;
            global.input_pressed[i] = 0;
            global.input_held[i] = 0;
        }
    }
}

function mp_send_pull(kind)
{
    mp_send_pull_to(kind, -1);
}

// Sends a pull to one peer (a struct), or to everyone.
function mp_send_pull_to(kind, sock)
{
    var px = global.mp_my_x;
    var py = global.mp_my_y;
    if (instance_exists(obj_mainchara))
    {
        px = obj_mainchara.x;
        py = obj_mainchara.y;
    }
    var rm = room;
    var plot = global.plot;
    var entry = 0;
    var dz = mp_dz();
    if (kind == 2)
    {
        rm = global.mp_pre_room;
        px = global.mp_pre_x;
        py = global.mp_pre_y;
        plot = global.mp_pre_plot;
        // (With the scene's number in the room, for a scene in parts: mp_cs_part_next.)
        entry = (global.mp_pre_entry ? 1 : 0) | (min(global.mp_pre_part, 127) << 1);
        dz = global.mp_pre_dz;
    }
    global.mp_sseq += 1;
    mp_log("send pull kind=" + string(kind) + " room=" + room_get_name(rm) + " " + string(px) + "," + string(py) + " plot=" + string(plot) + " entry=" + string(entry));
    mp_begin(30);
    mp_wu8(kind);
    mp_wu16(rm);
    mp_ws16(px);
    mp_ws16(py);
    mp_ws16(global.encounterno);
    mp_wval(plot);
    mp_wu8(entry);
    var party = [global.char[0], global.char[1], global.char[2]];
    if (kind == 2)
        party = global.mp_pre_party;
    mp_log("pull party " + string(party[0]) + string(party[1]) + string(party[2]));
    for (var i = 0; i < 3; i++)
        mp_wu8(party[i]);
    mp_wu8(dz);
    mp_wu16(kind == 1 ? global.mp_gid : 0);
    mp_wu8(global.mp_pull_mask >= 0 ? global.mp_pull_mask : (kind == 1 ? global.mp_b_mask : 255));
    mp_wu8(kind == 1 ? global.mp_b_story : 0);
    mp_wu8(kind == 1 ? global.mp_b_leader : 0);
    if (is_struct(sock))
        mp_send_to(sock);
    else
        mp_send();
}

function mp_send_cend()
{
    var px = 0;
    var py = 0;
    if (instance_exists(obj_mainchara))
    {
        px = obj_mainchara.x;
        py = obj_mainchara.y;
    }
    mp_begin(31);
    mp_wu16(room);
    mp_ws16(px);
    mp_ws16(py);
    mp_wu8(mp_dz());
    mp_send();
}

function mp_sync_recv(type, from, b, endpos = -1)
{
    if (type == 35) // who the host's turn barrier waits for
    {
        var ngid = buffer_read(b, buffer_u16);
        var nn = buffer_read(b, buffer_string);
        if (ngid != global.mp_gid)
            return;
        if (nn != global.mp_bwait_names)
            mp_log("barrier waits for: " + nn);
        global.mp_bwait_names = nn;
        global.mp_bwait_names_time = current_time;
        return;
    }
    if (type == 38) // everyone's ping
    {
        for (var rp = 0; rp < 8; rp++)
            global.mp_prtt[rp] = buffer_read(b, buffer_u16);
        return;
    }
    if (type == 39) // the host's battle setting
    {
        var was_open = global.mp_open;
        var was_noai = global.mp_noai;
        global.mp_open = buffer_read(b, buffer_u8);
        global.mp_noai = buffer_read(b, buffer_u8);
        var was_vote = global.mp_vote;
        global.mp_vote = buffer_read(b, buffer_u8);
        var was_rooms = global.mp_seprooms;
        global.mp_seprooms = buffer_read(b, buffer_u8);
        if (was_rooms != global.mp_seprooms)
            mp_notify(global.mp_seprooms ? "Host set rooms to: each their own" : "Host set rooms to: together");
        if (was_vote != global.mp_vote)
            mp_notify(global.mp_vote ? "Host set scene choices to: everyone votes" : "Host set scene choices to: the host picks");
        if (was_open != global.mp_open)
            mp_notify(global.mp_open ? "Host set battles to: open-world" : "Host set battles to: everyone gets pulled in");
        if (was_noai != global.mp_noai)
            mp_notify(global.mp_noai ? "Host set story fights to: players' heroes only" : "Host set story fights to: the whole party");
        return;
    }
    if (type == 36) // an overworld enemy was touched in the sender's game
    {
        var grm = buffer_read(b, buffer_u16);
        var gnm = buffer_read(b, buffer_string);
        var gx = buffer_read(b, buffer_s16);
        var gy = buffer_read(b, buffer_s16);
        mp_log("enemy " + gnm + " from " + string(gx) + "," + string(gy) + " was touched by " + string(from) + " in " + room_get_name(grm));
        // Both touched the same enemy at the same moment, too far apart to fight together.
        if (global.mp_enc_waiting && !global.mp_battle_pulled && from < global.mp_myid && global.mp_my_touch == (string(grm) + gnm + string(gx) + "," + string(gy)))
            global.mp_enc_lost = 1;
        mp_enemy_gone_add(grm, gnm, gx, gy);
        if (grm == room)
            mp_enemy_gone_apply();
        return;
    }
    if (type == 34) // the song the sender is playing
    {
        global.mp_pmus[from] = buffer_read(b, buffer_string);
        global.mp_pmus_vol[from] = buffer_read(b, buffer_u8) / 100;
        global.mp_pmus_pitch[from] = max(0.1, buffer_read(b, buffer_u8) / 100);
        // Mirroring their cutscene: their music.
        if (global.mp_sstate == 5 && from == global.mp_slead && global.mp_pmus[from] != "")
            mp_music_follow(from);
        // A song I took from them: their room's volume for it (Chapter 1 rooms that play it at 0.7).
        else if (global.mp_mus_from == from && global.mp_pmus[from] == mp_music_name() && variable_global_exists("currentsong"))
            mus_volume(global.currentsong[1], global.mp_pmus_vol[from], 15);
        return;
    }
    if (type == 37) // the music clock of the host or of my fight's leader
    {
        var mgid = buffer_read(b, buffer_u16);
        if (mgid != global.mp_gid)
            return;
        global.mp_ms_song = buffer_read(b, buffer_string);
        global.mp_ms_pos = buffer_read(b, buffer_f64);
        global.mp_ms_room = buffer_read(b, buffer_u16);
        global.mp_ms_battle = buffer_read(b, buffer_u8);
        global.mp_ms_time = current_time;
        global.mp_ms_new = 1;
        return;
    }
    if (type == 30) // PULL
    {
        var kind = buffer_read(b, buffer_u8);
        var rm = buffer_read(b, buffer_u16);
        var px = buffer_read(b, buffer_s16);
        var py = buffer_read(b, buffer_s16);
        var enc = buffer_read(b, buffer_s16);
        var plot = mp_rval(b);
        var entry = buffer_read(b, buffer_u8);
        var party = array_create(3, 0);
        for (var i = 0; i < 3; i++)
            party[i] = buffer_read(b, buffer_u8);
        var pdz = buffer_read(b, buffer_u8);
        var pgid = buffer_read(b, buffer_u16);
        var pmask = buffer_read(b, buffer_u8);
        var pstory = buffer_read(b, buffer_u8);
        var plead = buffer_read(b, buffer_u8);
        // Not invited: this fight isn't mine (it's how a far-away player stays out of it).
        if (kind == 1 && ((pmask >> global.mp_myid) & 1) == 0)
            return;
        // Two of us started the same fight at the same moment: the lower id is the fight.
        if (kind == 1 && global.mp_gid != 0)
        {
            var same_enc = enc == global.encounterno;
            if (pgid < global.mp_gid && same_enc && (global.mp_enc_waiting || (global.mp_b_active && global.mp_tgo_sent < 0)))
            {
                mp_log("same fight as " + string(from) + ": taking its id");
                global.mp_gid = pgid;
                global.mp_b_leader = plead;
                global.mp_b_mask |= pmask;
                if (global.mp_enc_waiting)
                    mp_enc_send_ready(1);
                else
                    mp_send_tdone(0, 0);
            }
            else if (pgid != global.mp_gid && mp_battle_ending())
            {
                // My fight is over, its last moments still on: a story that starts its next
                // fight right away (the Sound of Justice's two phases). Join it once mine ends.
                mp_log("called to fight " + string(pgid) + " as mine ends: joining after it");
                global.mp_pull = [kind, from, rm, px, py, enc, plot, 0, entry, party, pdz, pgid, pmask, pstory, plead, current_time];
                return;
            }
            else if (pgid != global.mp_gid && !(same_enc && pgid > global.mp_gid))
            {
                // Busy with a fight of my own (a story battle calls everyone): its leader needn't
                // wait for me. (Not to someone who'll take my id in a moment, as above.)
                mp_log("called to fight " + string(pgid) + " while in fight " + string(global.mp_gid) + ": busy");
                mp_begin(50);
                mp_wu16(pgid);
                mp_ws16(enc);
                mp_wu8(3);
                mp_send();
            }
            return;
        }
        if (is_array(global.mp_pull) && global.mp_pull[0] == 1 && kind != 1)
            return; // a pending battle pull wins
        if (!mp_room_ok(rm))
            return;
        global.mp_pull = [kind, from, rm, px, py, enc, plot, 0, entry, party, pdz, pgid, pmask, pstory, plead, current_time];
        mp_log("got pull kind=" + string(kind) + " from=" + string(from) + " sst=" + string(global.mp_sstate) + " ia=" + string(global.interact));
        mp_sync_try_pull();
        return;
    }
    if (type == 31) // CUTSCENE END
    {
        var rm2 = buffer_read(b, buffer_u16);
        var ex = buffer_read(b, buffer_s16);
        var ey = buffer_read(b, buffer_s16);
        var edz = buffer_read(b, buffer_u8);
        if (from != global.mp_slead)
            return;
        if (global.mp_sstate >= 3 && global.mp_sstate <= 5)
        {
            // Watched it: the screen fades out first, then the move to where the scene left the
            // party (mp_cs_end_fade_tick), and fades back in there, like a door.
            if (!is_array(global.mp_end_fade))
            {
                global.mp_end_fade = [rm2, ex, ey, edz, from];
                global.mp_end_fade_a = 0;
            }
            return;
        }
        if (global.mp_sstate == 2)
            global.mp_lead_done = 1;
        return;
    }
    if (type == 33) // leader's current dialogue, for spectators
    {
        var txt = buffer_read(b, buffer_string);
        if (from == global.mp_slead)
            global.mp_watch_text = txt;
        return;
    }
    if (type == 66) // what a player is reading, talking to someone on their own
    {
        var tt = buffer_read(b, buffer_string);
        if (from < 8)
        {
            global.mp_ptalk[from] = tt;
            global.mp_ptalk_t[from] = current_time;
            // (Since build 21: the face in their box, global.fc / global.fe; 0 = none.)
            if (!variable_global_exists("mp_ptalk_fc"))
            {
                global.mp_ptalk_fc = array_create(8, 0);
                global.mp_ptalk_fe = array_create(8, 0);
                global.mp_ptalk_snd = array_create(8, -1);
            }
            global.mp_ptalk_fc[from] = 0;
            global.mp_ptalk_fe[from] = 0;
            global.mp_ptalk_snd[from] = -1;
            if (endpos > 0 && buffer_tell(b) + 2 <= endpos)
            {
                global.mp_ptalk_fc[from] = buffer_read(b, buffer_u8);
                global.mp_ptalk_fe[from] = buffer_read(b, buffer_u8);
                if (buffer_tell(b) + 2 <= endpos)
                    global.mp_ptalk_snd[from] = buffer_read(b, buffer_s16);
            }
        }
        return;
    }
    if (type == 65) // the host picked an answer in my scene
    {
        var hv = buffer_read(b, buffer_s8);
        if (from == 0 && global.mp_sstate == 1 && current_time < global.mp_hp_late_until)
        {
            global.mp_hp_late_until = 0;
            mp_log("choice: the host's late answer " + string(hv) + " dropped (I had picked)");
        }
        else if (from == 0 && global.mp_sstate == 1)
        {
            global.mp_hp_val = hv;
            global.mp_hp_t = current_time;
            mp_log("choice: the host picked " + string(hv));
        }
        return;
    }
    if (type == 32) // CHOICE
    {
        var seq = buffer_read(b, buffer_u16);
        var val = buffer_read(b, buffer_s8);
        if (global.mp_role == 1 && (current_time - global.mp_hp_sent_t) < 4000)
            return; // (my own pick, coming back from the scene's leader)
        if (from == global.mp_slead)
        {
            ds_map_set(global.mp_choices, seq, val);
            global.mp_mir_choice = val;
            global.mp_mir_choice_t = current_time;
        }
        return;
    }
}

// ---------------------------------------------------------------- music
// Rooms only start their own song when nothing is playing, so a player moved by the mod (join,
// pull, end of a cutscene) would keep the previous room's song. Everyone announces what they
// play; whoever is moved to someone plays the same song.

function mp_cutscene_master_exists()
{
    var o = asset_get_index("obj_cutscene_master");
    return o >= 0 && instance_exists(o);
}

function mp_music_name()
{
    var nm = "";
    if (variable_global_exists("currentsong") && is_array(global.currentsong) && snd_is_playing(global.currentsong[1]))
    {
        global.mp_tmp_mus = "";
        with (obj_astream)
        {
            if (variable_instance_exists(id, "songname") && variable_instance_exists(id, "mystream") && mystream == global.currentsong[0])
                global.mp_tmp_mus = songname;
        }
        nm = global.mp_tmp_mus;
    }
    return nm;
}

function mp_music_tick()
{
    if (global.mp_mus_pending >= 0 && (global.mp_frame mod 5) == 0)
    {
        if (global.mp_frame > global.mp_mus_until)
            global.mp_mus_pending = -1;
        else if (global.mp_pmus[global.mp_mus_pending] != "")
            mp_music_follow(global.mp_mus_pending);
    }
    if ((global.mp_frame mod 15) != 0 || !mp_on())
        return;
    var nm = mp_music_name();
    // (Also every 2 s: a song that fades in or out sends its volume as it goes.)
    if (nm != global.mp_mus_sent || (global.mp_frame mod 60) == 0)
    {
        global.mp_mus_sent = nm;
        mp_begin(34);
        mp_wstr(nm);
        mp_wu8(round(mp_music_vol() * 100));
        mp_wu8(round(mp_music_pitch() * 100));
        mp_send();
    }
}

// The room's volume for the song I'm playing (0-1), without my own volume setting.
function mp_music_vol()
{
    if (!variable_global_exists("currentsong") || !is_array(global.currentsong) || !snd_is_playing(global.currentsong[1]))
        return 1;
    var master = global.flag[16];
    if (!is_real(master) || master <= 0)
        return 1;
    // (mus_loop_ext sets it on the song itself, mus_volume on the playing copy.)
    return clamp(audio_sound_get_gain(global.currentsong[0]) * audio_sound_get_gain(global.currentsong[1]) / master, 0, 1);
}

// Its pitch (mus_loop_ext: some Chapter 1 scenes play their song slower).
function mp_music_pitch()
{
    if (!variable_global_exists("currentsong") || !is_array(global.currentsong) || !snd_is_playing(global.currentsong[1]))
        return 1;
    return clamp(audio_sound_get_pitch(global.currentsong[0]), 0.1, 2.5);
}

// Music clock: once a second the host sends its song and how far into it it is. A client in the
// same room or battle moves its playback to match, and changes song if it stays on a different one.
function mp_music_clock_tick()
{
    // In a fight its leader's music is the fight's; otherwise the host's is the world's.
    var in_fight = mp_in_battle_scene() && global.mp_gid != 0;
    if (in_fight ? mp_b_lead() : (global.mp_role == 1))
    {
        if ((global.mp_frame mod 30) != 0)
            return;
        var nm = mp_music_name();
        mp_begin(37);
        mp_wu16(in_fight ? global.mp_gid : 0);
        mp_wstr(nm);
        mp_wf64(nm != "" ? audio_sound_get_track_position(global.currentsong[1]) : 0);
        mp_wu16(room);
        mp_wu8(mp_in_battle_scene() ? 1 : 0);
        mp_send();
        return;
    }
    if (global.mp_ms_new)
    {
        global.mp_ms_new = 0;
        mp_music_clock_apply();
    }
}

function mp_music_clock_apply()
{
    var mine_battle = mp_in_battle_scene();
    var together = mine_battle ? (global.mp_ms_battle == 1) : (global.mp_ms_battle == 0 && global.mp_ms_room == room);
    if (!together)
    {
        global.mp_ms_mismatch = 0;
        return;
    }
    var mine = mp_music_name();
    if (mine != global.mp_ms_song)
    {
        // A scene may be changing the music on purpose, and the two games can reach it at
        // slightly different times: only step in when nothing is going on and it stays different.
        if (!mine_battle && (global.interact != 0 || mp_cutscene_running() || mp_room_event_active() || global.mp_sstate != 0))
        {
            global.mp_ms_mismatch = 0;
            return;
        }
        global.mp_ms_mismatch += 1;
        if (global.mp_ms_mismatch < 3)
            return;
        global.mp_ms_mismatch = 0;
        mp_log("music differs from the host: mine '" + mine + "', host '" + global.mp_ms_song + "'");
        if (global.mp_ms_song == "")
        {
            if (variable_global_exists("currentsong") && is_array(global.currentsong) && snd_is_playing(global.currentsong[1]))
                snd_stop(global.currentsong[1]);
        }
        else
        {
            global.mp_pmus[0] = global.mp_ms_song;
            mp_music_follow(0);
        }
        return;
    }
    global.mp_ms_mismatch = 0;
    if (mine == "")
        return;
    var inst = global.currentsong[1];
    var len = audio_sound_length(inst);
    if (len <= 0)
        return;
    // Half the round trip plus however long ago the message arrived.
    var expected = (global.mp_ms_pos + ((current_time - global.mp_ms_time + (global.mp_rtt / 2)) / 1000)) mod len;
    var cur = audio_sound_get_track_position(inst);
    var drift = expected - cur;
    // Either side may have just looped.
    if (drift > (len / 2))
        drift -= len;
    if (drift < (-len / 2))
        drift += len;
    global.mp_ms_samples += 1;
    if (abs(drift) > 0.1)
    {
        audio_sound_set_track_position(inst, expected);
        mp_log("music corrected: drift=" + string_format(drift, 1, 3) + " song=" + mine);
    }
    else if ((global.mp_ms_samples mod 5) == 0)
    {
        mp_log("music in sync: drift=" + string_format(drift, 1, 3) + " song=" + mine);
    }
}

// Play the same song as player pid (after being moved to them).
function mp_music_follow(pid)
{
    if (pid < 0 || pid >= 8)
        return;
    var want = global.mp_pmus[pid];
    if (want == "")
    {
        // Their announcement hasn't arrived yet (just joined): do it as soon as it does.
        global.mp_mus_pending = pid;
        global.mp_mus_until = global.mp_frame + 900;
        return;
    }
    global.mp_mus_pending = -1;
    if (want == "menu.ogg" || want == mp_music_name())
        return;
    if (!variable_global_exists("currentsong") || !is_array(global.currentsong))
        return;
    if (snd_is_playing(global.currentsong[1]))
        snd_stop(global.currentsong[1]);
    global.currentsong[0] = snd_init(want);
    snd_pitch(global.currentsong[0], global.mp_pmus_pitch[pid]);
    global.currentsong[1] = mus_loop(global.currentsong[0]);
    mus_volume(global.currentsong[1], global.mp_pmus_vol[pid], 0);
    global.mp_mus_from = pid;
    mp_log("music follows player " + string(pid) + ": " + want + " at " + string(global.mp_pmus_vol[pid]) + ", pitch " + string(global.mp_pmus_pitch[pid]));
}

// Tries to act on a received pull; may be deferred while a local dialogue finishes.
function mp_sync_try_pull()
{
    var p = global.mp_pull;
    if (!is_array(p))
        return;
    var kind = p[0];
    var from = p[1];
    // A story cutscene while I'm fighting: come along when the fight is over, if it's still on.
    if (kind == 2 && global.mp_open && (mp_in_battle_scene() || global.mp_enc_waiting))
    {
        global.mp_pull[7] += 1;
        if (global.mp_pull[7] > 3600 || ((global.mp_pstate[from] & 2) == 0 && global.mp_pull[7] > 150))
            global.mp_pull = -1;
        return;
    }
    // (Called to the next fight while mine was ending, see above: wait for mine to be gone.)
    if (kind == 1 && mp_in_battle_scene() && p[11] != global.mp_gid && global.mp_gid != 0 && mp_battle_ending())
    {
        global.mp_pull[7] += 1;
        if (global.mp_pull[7] > 600)
            global.mp_pull = -1;
        return;
    }
    if (mp_in_battle_scene() || global.mp_battle_pulled)
    {
        global.mp_pull = -1;
        return;
    }
    if (kind == 2 && mp_credits_running())
    {
        global.mp_pull = -1;
        return;
    }
    if (kind == 2 && variable_global_exists("plot") && p[6] < global.plot)
    {
        // Their cutscene starts from earlier in the story than we are: we've had it already.
        mp_log("pull dropped: plot " + string(p[6]) + " < " + string(global.plot));
        global.mp_pull = -1;
        return;
    }
    if (kind == 2 && global.interact == 0 && p[2] == global.mp_last_cs_room && p[6] <= global.mp_last_cs_plot && (current_time - global.mp_last_cs_end) < 60000
        && ((p[8] & 1) || point_distance(p[3], p[4], global.mp_last_cs_x, global.mp_last_cs_y) < 80)
        && !(p[2] == global.mp_cs_part_room && (p[8] >> 1) > global.mp_last_cs_part))
    {
        // The same cutscene just played in my own game (e.g. they arrived while it was on). (One
        // started further on in the room is the scene's next part: Chapter 1's closet, whose end
        // takes everyone into the Dark World. So is one that is a later scene in this room than
        // the last I had, counting the ones I watched: Chapter 5's party jail, whose second part
        // starts where the first did.)
        mp_log("pull dropped: just had that cutscene here");
        global.mp_pull = -1;
        return;
    }
    if (kind == 2 && global.mp_slead == from && global.mp_sstate != 0)
    {
        global.mp_pull = -1;   // already with them
        return;
    }
    if (kind == 2 && global.mp_lock_pid != from)
    {
        // Not the scene the host let go ahead (another one started at the same moment, or a
        // repeat): wait a moment in case the host's word is still on its way, then drop it.
        // (Also in real time: a player who just joined gets the host's word about the lock a
        // moment after the pull, later still on a bad network.)
        global.mp_pull[7] += 1;
        if (global.mp_pull[7] > 150 && current_time - global.mp_pull[15] > 5000)
        {
            mp_log("pull dropped: " + string(from) + " doesn't hold the scene lock (" + string(global.mp_lock_pid) + ")");
            global.mp_pull = -1;
        }
        return;
    }
    if (kind == 2 && global.mp_lock_waiting && global.mp_sstate == 0 && room == p[2] && p[6] == global.mp_pre_plot)
    {
        // The same room's cutscene from the same point of the story started in both games at the
        // same moment and theirs went first:
        // watch theirs instead of playing it a second time afterwards.
        mp_log("same scene as " + string(from) + ", who went first: watching theirs");
        mp_lock_done();
        global.mp_pull = -1;
        global.mp_classify = 0;
        mp_mirror_start(from, p[2]);
        return;
    }
    // (A battle pull never waits for my own cutscene: the battle is already running for them, and
    // a cutscene of mine that leads into the same fight would start it again here from turn 0
    // while they are further on. My cutscene is cut short when I join, see mp_kill_scenes.)
    if (kind == 2 && global.mp_sstate != 0)
    {
        // Busy with a cutscene in our own game (or watching another one). If it starts the
        // battle by itself the pull is dropped above (we're in battle); otherwise join
        // afterwards if their event is still going.
        global.mp_pull[7] += 1;
        var going = (global.mp_pstate[from] & 1) != 0;
        if (kind == 2)
            going = (global.mp_pstate[from] & 2) != 0;
        if (global.mp_pull[7] > 3600 || (!going && global.mp_pull[7] > 150))
            global.mp_pull = -1;
        return;
    }
    // (While mirroring a cutscene my character is switched off, but I can still be pulled: a story
    // battle that the cutscene starts, like the Roaring Knight's, must take me along.)
    if (!instance_exists(obj_mainchara) && global.mp_sstate != 5)
    {
        // Title screen / file select: cannot be pulled yet.
        if (kind == 1 && global.mp_pull[7] == 0)
            mp_enc_send_ready(2);
        global.mp_pull[7] += 1;
        if (p[7] > 300)
            global.mp_pull = -1;
        return;
    }
    // A battle that already finished (or whose last enemy just went) is not worth joining. (Not
    // for a fresh pull: a fight is just starting then. A story that starts its next fight right
    // after the last one, like the Sound of Justice's two phases, sends the pull while the state I
    // have from that player is still the last fight's ending; its fight start waits for us without
    // sending new state.)
    if (kind == 1 && (global.mp_pstate[from] & 128) != 0 && current_time - p[15] > 3000)
    {
        mp_log("pull dropped: " + string(from) + "'s fight is ending");
        global.mp_pull = -1;
        return;
    }
    if (kind == 1 && (global.mp_pstate[from] & 1) == 0 && p[7] > 150)
    {
        global.mp_pull = -1;
        return;
    }
    var busy = global.interact != 0 && global.mp_sstate == 0;
    if (kind == 2 && busy && global.mp_classify > 0 && !global.mp_pre_z && room == p[2])
    {
        // The same cutscene just started in my game too: watch theirs instead (mine is switched off).
        global.mp_pull = -1;
        global.mp_classify = 0;
        mp_mirror_start(from, p[2]);
        return;
    }
    if (kind == 2 && busy && mp_cutscene_running())
    {
        // Never cut short a story cutscene playing in my own game; join afterwards if the
        // other player's event is still going.
        global.mp_pull[7] += 1;
        var still = (global.mp_pstate[from] & 2) != 0;
        if (kind == 1)
            still = (global.mp_pstate[from] & 1) != 0;
        if (global.mp_pull[7] > 3600 || (!still && global.mp_pull[7] > 150))
            global.mp_pull = -1;
        return;
    }
    // Let a local conversation or room transition finish (up to ~3 seconds).
    if (busy && p[7] < 90)
    {
        global.mp_pull[7] += 1;
        return;
    }
    if (busy)
        mp_close_local_dialogue();
    global.mp_pull = -1;
    global.mp_slead = from;
    // Catch up on shared state that arrived while busy, then take the leader's party
    // (the battle's, or from just before the cutscene): the event may need its members.
    mp_vars_apply_queue();
    var vc = mp_var_index("char");
    var pp = p[9];
    var dz_changed = mp_dz_take(p[10]);
    var party_changed = false;
    var local_party = kind == 1 && global.mp_open && !p[13];
    // (Put back if the fight is over before I get there: mp_enc_cancel.)
    global.mp_party_prepull = (kind == 1 && !local_party) ? [global.char[0], global.char[1], global.char[2]] : -1;
    for (var i = 0; i < 3; i++)
    {
        if (global.char[i] != pp[i])
            party_changed = true;
        if (!local_party)
            mp_var_apply(vc, i, pp[i]);
    }
    mp_log("pull: leader's party " + string(pp[0]) + string(pp[1]) + string(pp[2]) + (local_party ? " (kept mine)" : " taken"));
    var was_mirror = global.mp_sstate == 5;
    if (was_mirror)
        mp_mirror_reset();
    if (kind == 1)
    {
        global.mp_gid = p[11];
        global.mp_b_mask = p[12] | (1 << global.mp_myid);
        global.mp_b_story = p[13];
        global.mp_b_open = global.mp_open;
        global.mp_b_leader = p[14];
        global.mp_tgo_sent = -1;
        if (local_party)
            mp_party_set_local(pp);
        // (Entering the room again can run the room's own party setup, e.g. Chapter 5's
        // obj_dw_garden_aqua: setparty(1, 1) on Create. The leader's party is put back at Room Start.)
        global.mp_pull_party = local_party ? -1 : [pp[0], pp[1], pp[2]];
        with (obj_mainchara)
            visible = 1;
        global.interact = 0;
        global.mp_sstate = 0;
        global.encounterno = p[5];
        global.mp_battle_pulled = 1;
        global.mp_battle_from = from;
        global.mp_battle_from_seen = 0;
        mp_log("joining " + global.mp_pname[from] + "'s battle");
        global.mp_warp_mus = from;
        // (A room switched off for a mirrored cutscene is built again.)
        global.mp_warp_reenter = dz_changed || was_mirror;
        mp_warp(p[2], p[3], p[4], 1);
    }
    else
    {
        // Their story progress from before the cutscene (never moving ours backwards).
        if (p[6] > global.plot)
            global.plot = p[6];
        // Their cutscene plays only in their game; mine shows it (scr_mp_mirror).
        mp_mirror_start(from, p[2]);
    }
}

// Something that is (or may become) a story cutscene is playing in my own game.
function mp_cutscene_running()
{
    if (mp_rhythm_song_on())
        return false;
    if (global.mp_classify > 0 && !global.mp_pre_z)
        return true;
    var cm = asset_get_index("obj_cutscene_master");
    if (cm >= 0 && instance_exists(cm))
        return true;
    // Chapter 1 has no cutscene master: its story controllers are obj_*event objects with a
    // `con` state counter that is above 0 while they play.
    if (global.mp_chapter == 1 && global.interact != 0)
        return mp_ch1_event_running();
    return false;
}

function mp_ch1_event_running()
{
    mp_ch1_event_scan();
    return global.mp_ch1ev_value;
}

// Chapter 1 has no cutscene master. Its story controllers are obj_*event objects whose `con`
// counter goes up while they play and then stays put. A story event that leads into a battle
// in the same room keeps going after it (Ralsei's castle scene: battle at con 72, story up to
// con 109), so "still playing" is: con above 0 and changed in the last 10 seconds.
// Chapter 1's story scene objects: the "...event" ones, and the scenes named otherwise (the
// classroom, the car, the King, the school lobby, Kris's room, the fountain, Lancer's chases...).
function mp_ch1_scene_name(nm)
{
    if (string_pos("event", nm) > 0 || string_pos("cutscene", nm) > 0)
        return true;
    switch (nm)
    {
        case "obj_classscene":
        case "obj_krisroom":
        case "obj_fountainkris":
        case "obj_lancerchase2":
        case "obj_lancerscare2":
        case "obj_rudy":
        case "obj_dustpile_susie":
        case "obj_thrashafter_follow":
            return true;
    }
    return false;
}

function mp_ch1_event_scan()
{
    if ((global.mp_frame - global.mp_ch1ev_frame) < 10)
        return;
    global.mp_ch1ev_frame = global.mp_frame;
    var running = false;
    var active = false;
    var fr = global.mp_frame;
    with (all)
    {
        var nm = object_get_name(object_index);
        if (string_pos("obj_", nm) == 1 && mp_ch1_scene_name(nm) && variable_instance_exists(id, "con"))
        {
            if (is_real(con))
            {
                if (!variable_instance_exists(id, "mp_lastcon") || mp_lastcon != con)
                {
                    mp_lastcon = con;
                    mp_conframe = fr;
                }
                var recent = (fr - mp_conframe) < 300;
                // (The scenes not named "...event" sit at a low con while the room is played
                // freely, the classroom at 11: for those, only a con that just changed counts.)
                if (con > 0 && (recent || (con < 90 && string_pos("event", nm) > 0)))
                    running = true;
                if (con > 0 && recent)
                    active = true;
            }
        }
    }
    global.mp_ch1ev_value = running;
    global.mp_ch1ev_active = active;
}

// A story event is playing in this room right now (whether or not it has control of the
// player at this moment): rebuilding the room would delete it, and in Chapter 1 such an event
// deletes itself on the rebuilt room when the plot it set is already there, so the story
// could never finish (a softlock that also survives reloading the save).
function mp_room_event_active()
{
    if (mp_cutscene_running())
        return true;
    if (global.mp_chapter != 1)
        return false;
    mp_ch1_event_scan();
    return global.mp_ch1ev_active;
}

// I am now playing the cutscene `from` leads, in my own game.
function mp_close_local_dialogue()
{
    with (obj_writer)
        instance_destroy();
    with (obj_dialoguer)
        instance_destroy();
    with (obj_choicer_neo)
        instance_destroy();
    global.interact = 0;
    global.mp_local_dlg = 0;
}

// Called once we are standing where the leader was when the cutscene started.
// (mp_warp_place already released the warp's interact = 3; a cutscene that started on
// entering the room may have set it to 1 by now, which must be kept.)
function mp_sync_arrived()
{
    global.mp_wait = 0;
}

function mp_sync_tick()
{
    mp_spec_tick();
    mp_gameover_tick();
    mp_talk_tick();
    mp_minigame_tick();
    var ia = global.interact;
    // (Chapter 3's band song is not a shared scene: everyone plays it in their own game.)
    if (ia != 0 && mp_rhythm_song_on())
        ia = 0;
    var battle = mp_in_battle_scene();
    if (instance_exists(obj_mainchara))
    {
        global.mp_hist_i = (global.mp_hist_i + 1) mod 16;
        global.mp_hist_x[global.mp_hist_i] = obj_mainchara.x;
        global.mp_hist_y[global.mp_hist_i] = obj_mainchara.y;
    }
    if (ia == 0)
        global.mp_room_calm = 1;
    mp_lock_host_tick();
    if (is_array(global.mp_pull))
        mp_sync_try_pull();

    if (battle && global.mp_battle_pulled && mp_cutscene_master_exists() && !variable_global_exists("mp_scene_in_battle_logged"))
    {
        global.mp_scene_in_battle_logged = 1;
        mp_log("SCENE-IN-BATTLE: a cutscene is running in a battle I was pulled into");
    }
    // Battle started in my game.
    if (battle && !global.mp_battle_seen)
    {
        global.mp_battle_seen = 1;
        if (!global.mp_battle_pulled && (global.mp_sstate == 0 || global.mp_sstate == 1))
        {
            mp_gid_ensure(255, !instance_exists(obj_testoverworldenemy));
            mp_send_pull(1);
        }
    }
    if (!battle && global.mp_battle_seen && !instance_exists(obj_battlecontroller) && !instance_exists(obj_testoverworldenemy))
    {
        global.mp_battle_seen = 0;
        global.mp_battle_pulled = 0;
    }

    if (ia != 0 && room == global.mp_last_cs_room)
        global.mp_last_cs_end = current_time;
    // The room as it was on the last free frame: a scene started with Z already ran its first step
    // (cutscene controller, actors, hiding me) before the rise is seen here.
    if (ia == 0)
    {
        global.mp_free_master = mp_newest_master();
        global.mp_free_actors = mp_actor_count();
        global.mp_free_vis = instance_exists(obj_mainchara) ? obj_mainchara.visible : 1;
    }
    if (ia != global.mp_prev_interact)
        mp_log("interact " + string(global.mp_prev_interact) + "->" + string(ia) + " sst=" + string(global.mp_sstate) + " room=" + room_get_name(room) + " rf=" + string(global.mp_room_frames) + " z=" + string(global.mp_frame - global.mp_lastz) + " plot=" + string(global.plot));
    switch (global.mp_sstate)
    {
        case 0:
            if (mp_mirror_after_check(ia))
                break;
            if (mp_story_rise(ia, battle))
                global.mp_classify = 1;
            else if (global.mp_prev_interact == 0 && ia != 0)
                global.mp_local_dlg = 1;
            if (ia == 0)
            {
                global.mp_local_dlg = 0;
                global.mp_solo_scene = 0;
            }
            var scene_now = mp_classify_step(ia, battle);
            // A story cutscene that started while I was alone (nobody connected yet): if someone
            // joins while it's still going, it becomes a shared one then, so the newcomer is pulled
            // into it instead of starting the room's scene again in its own game.
            if (scene_now && mp_player_count() <= 1)
                global.mp_solo_scene = 1;
            else if (global.mp_solo_scene && ia != 0 && !battle && mp_player_count() > 1)
            {
                global.mp_solo_scene = 0;
                mp_log("someone joined during my cutscene: sharing it");
                scene_now = true;
            }
            if (scene_now && mp_player_count() > 1)
            {
                if (mp_lock_ok())
                    mp_lead_start();
                else
                    mp_log("scene waits for the host's go");
            }
            else if (global.mp_lock_waiting)
            {
                if (ia == 0 && !battle)
                {
                    mp_log("scene ended while waiting for the host's go");
                    mp_lock_done();
                }
                else if (global.mp_lock_pid == global.mp_myid)
                {
                    global.mp_lock_waiting = 0;
                    mp_log("scene goes on: the host said go");
                    mp_lead_start();
                }
                else
                    mp_lock_request();
            }
            break;
        case 1:
            // The next cutscene started right after this one (only a moment of walking in
            // between, or straight through a door): pull whoever is walking around again.
            if (mp_story_rise(ia, battle))
                global.mp_classify = 1;
            if (mp_classify_step(ia, battle))
                mp_send_pull(2);
            // Someone who joins (or comes back after a crash) while my cutscene is on is pulled into
            // it too; their game waits for that pull (mp_join_warp_tick).
            var others = mp_others_mask();
            var fresh = others & ~global.mp_lead_mask;
            global.mp_lead_mask = others;
            if (fresh != 0 && ia != 0)
            {
                mp_log("a player joined during my cutscene: pulling them in (mask " + string(fresh) + ")");
                global.mp_pull_mask = fresh;
                mp_send_pull(2);
                global.mp_pull_mask = -1;
            }
            if ((global.mp_frame mod 6) == 0)
            {
                var lt = mp_dialogue_text();
                if (lt != global.mp_lead_text)
                {
                    global.mp_lead_text = lt;
                    mp_begin(33);
                    mp_wstr(lt);
                    mp_send();
                }
            }
            if (ia == 0 && !battle)
            {
                global.mp_idle += 1;
                if (global.mp_idle > 20)
                {
                    // The story changes from the cutscene go out first: spectators are
                    // moved to where it ended, which may need them (e.g. new party members).
                    mp_vars_send_changes(true);
                    mp_send_cend();
                    global.mp_sstate = 0;
                    global.mp_slead = -1;
                    mp_lock_done();
                }
            }
            else
            {
                global.mp_idle = 0;
            }
            break;
        case 2:
            if (ia == 0 && !battle)
            {
                global.mp_idle += 1;
                if (global.mp_idle > 20)
                {
                    global.mp_sstate = 0;
                    global.mp_slead = -1;
                }
            }
            else
            {
                global.mp_idle = 0;
            }
            break;
        case 3:
            if (global.mp_wait >= 0 && !global.mp_warp_pending)
            {
                global.mp_wait += 1;
                if (ia == 1 || battle)
                {
                    global.mp_sstate = 2;
                    global.mp_idle = 0;
                }
                else if (global.mp_wait > 90)
                {
                    global.mp_sstate = 4;
                    global.mp_lead_free = 0;
                    mp_log("cutscene did not start here: watching");
                }
            }
            if (!global.mp_pconn[global.mp_slead])
            {
                global.mp_sstate = 0;
                global.interact = 0;
            }
            break;
        case 5:
            mp_mirror_follow_tick();
            break;
        case 4:
            global.interact = 1;
            if (!global.mp_pconn[global.mp_slead])
            {
                global.mp_sstate = 0;
                global.interact = 0;
            }
            // Safety valve: the leader has been walking around freely for a while (their
            // "cutscene" was something tiny that only concerned their game).
            if ((global.mp_pstate[global.mp_slead] & 4) == 0)
                global.mp_lead_free += 1;
            else
                global.mp_lead_free = 0;
            if (global.mp_lead_free > 90)
            {
                mp_log("leader is walking around again: released");
                global.mp_sstate = 0;
                global.mp_slead = -1;
                global.mp_watch_text = "";
                global.interact = 0;
            }
            break;
    }
    global.mp_prev_interact = (global.interact != 0 && mp_rhythm_song_on()) ? 0 : global.interact;
    if (global.interact == 0 && global.mp_sstate <= 1)
    {
        global.mp_calm_plot = global.plot;
        global.mp_calm_party = [global.char[0], global.char[1], global.char[2]];
        global.mp_calm_dz = mp_dz();
        global.mp_calm_room = room;
    }
}

// Lead the shared cutscene playing in my game (the host gave me the lock): pull the others in.
function mp_lead_start()
{
    global.mp_lock_waiting = 0;
    global.mp_sstate = 1;
    global.mp_idle = 0;
    global.mp_lead_text = "";
    global.mp_slead = global.mp_myid;
    global.mp_lead_mask = mp_others_mask();
    mp_send_pull(2);
}

// The other connected players, one bit each.
function mp_others_mask()
{
    var m = 0;
    for (var i = 0; i < 8; i++)
    {
        if (global.mp_pconn[i] && i != global.mp_myid)
            m |= 1 << i;
    }
    return m;
}

// True when interact just went up for something that looks like a story cutscene (not the
// player pressing Z on something); records where and when it started for mp_send_pull(2).
function mp_story_rise(ia, battle)
{
    // A door transition (interact 3) handing straight over to a cutscene counts too.
    var rise = ia != 0 && (global.mp_prev_interact == 0 || (global.mp_prev_interact == 3 && ia == 1 && global.mp_room_frames < 30));
    if (!rise)
        return false;
    var talked = (global.mp_frame - global.mp_lastz) <= 3;
    if (ia != 1 || battle || global.mp_warp_pending || mp_battle_starting())
        return false;
    // Events on the Chapter 3 board happen on each player's own board, and the end credits
    // run in each player's own game (their rooms need the credits' own objects).
    if (mp_board_on() || mp_credits_running())
        return false;
    // Shadow Mantle's outro: everyone fought their own copy of him, so each plays their own outro
    // (a watcher's mirror of it drew no board TV and the heroes on top of each other).
    var smo = asset_get_index("obj_shadow_mantle_enemy_outro");
    if (smo >= 0 && instance_exists(smo))
    {
        mp_log("Shadow Mantle's outro: my own, not a scene for the others");
        return false;
    }
    // Where the leader stood when the cutscene triggered: standing there re-triggers
    // position-based cutscenes in the pulled players' games.
    // (A couple of frames back: a cutscene may move the player away on its first frame.)
    var hi = global.mp_hist_i;
    if (global.mp_room_frames >= 4)
        hi = (global.mp_hist_i + 14) mod 16;
    global.mp_pre_room = room;
    global.mp_pre_x = global.mp_hist_x[hi];
    global.mp_pre_y = global.mp_hist_y[hi];
    // Story progress from before the cutscene, so it triggers for them too.
    global.mp_pre_plot = global.mp_calm_plot;
    global.mp_pre_party = global.mp_calm_party;
    // (The world as well, unless that was in another room: a scene that starts on entering a room
    // after a join or a pull, before I was ever free there, would send the last room's world, and
    // the players watching it end up in the Dark World in a Light World room: Chapter 4 church.)
    global.mp_pre_dz = global.mp_calm_room == room ? global.mp_calm_dz : mp_dz();
    // Started on entering the room: pulled players must enter it as well.
    global.mp_pre_entry = global.mp_room_frames < 30 || !global.mp_room_calm;
    // (Cutscene controllers can linger after their cutscene: only a new one counts.)
    global.mp_pre_master = mp_newest_master();
    global.mp_pre_actors = mp_actor_count();
    global.mp_last_cs_room = room;
    global.mp_last_cs_plot = global.mp_pre_plot;
    global.mp_last_cs_x = global.mp_pre_x;
    global.mp_last_cs_y = global.mp_pre_y;
    global.mp_last_cs_t = current_time;
    global.mp_pre_part = mp_cs_part_next(room);
    global.mp_last_cs_part = global.mp_pre_part;
    // Started with Z (talking, a save point, a shop): only mine, unless it turns out to be a story
    // scene (mp_classify_step: Chapter 2's Queen arcade starts the whole boxing scene from a Z).
    global.mp_pre_z = talked;
    global.mp_pre_vis = 1;
    global.mp_pre_mx = 0;
    global.mp_pre_my = 0;
    if (instance_exists(obj_mainchara))
    {
        global.mp_pre_vis = obj_mainchara.visible;
        global.mp_pre_mx = obj_mainchara.x;
        global.mp_pre_my = obj_mainchara.y;
    }
    if (talked)
    {
        global.mp_pre_master = global.mp_free_master;
        global.mp_pre_actors = global.mp_free_actors;
        global.mp_pre_vis = global.mp_free_vis;
    }
    return true;
}

// The chapter's end credits are playing in my game.
function mp_credits_running()
{
    var names = ["obj_credits", "obj_credits_2", "obj_credits_ch3", "obj_credits_ch4", "obj_credits_ch5", "obj_credits_ch5_audio", "obj_credits_ch5_transition"];
    for (var i = 0; i < array_length(names); i++)
    {
        var o = asset_get_index(names[i]);
        if (o >= 0 && instance_exists(o))
            return true;
    }
    return false;
}

// Rooms players may be moved into (never Game Over, title or menu rooms).
function mp_room_ok(rm)
{
    if (!room_exists(rm))
        return false;
    var n = room_get_name(rm);
    return string_pos("room_", n) == 1 && string_pos("gameover", n) == 0;
}

// The opening of a chapter before its first real room (title, the legend, the intro that leads to
// the file select) and the developers' test rooms: nowhere to send a player who is in the game.
function mp_room_title(rm)
{
    var n = room_get_name(rm);
    return n == "room_intro" || string_pos("room_intro_ch", n) == 1 || n == "room_title_placeholder"
        || n == "room_legend" || n == "room_legend_neo" || n == "room_battletest" || n == "room_gms_debug_failsafe"
        || (string_pos("room_", n) == 1 && string_pos("_tester", n) > 0);
}

// Instance id of the newest cutscene controller (Chapter 2+), or -1.
function mp_newest_master()
{
    var cm = asset_get_index("obj_cutscene_master");
    var best = -1;
    if (cm >= 0)
    {
        with (cm)
        {
            if (real(id) > best)
                best = real(id);
        }
    }
    return best;
}

// Decides whether what started without the player pressing Z (mp_story_rise) is a story
// cutscene. mp_classify counts the frames it has been going (0: nothing to decide).
// Returns true once, at the moment the others should be pulled in.
function mp_classify_step(ia, battle)
{
    if (global.mp_classify <= 0)
        return false;
    // (A cutscene may move to another room early on: the others still start where it began.)
    if (ia == 0 || battle || mp_battle_starting())
    {
        global.mp_classify = 0;
        return false;
    }
    // The game takes control for something only I do (sliding down a slope, the checker path
    // throwing me back to its start): never a scene for the others.
    if (mp_local_action())
    {
        global.mp_classify = 0;
        mp_log("only mine (a slope, the checker path): not a scene");
        return false;
    }
    global.mp_classify += 1;
    if (global.mp_classify < 20)
        return false;
    // A story cutscene does something a text box that pops up by itself ("there's nothing
    // that way") doesn't: starts a cutscene controller (Chapter 2+), moves the story on,
    // creates actors, hides or moves the player, or stops the party following.
    var strong = mp_newest_master() > global.mp_pre_master || global.plot != global.mp_pre_plot || mp_actor_count() > global.mp_pre_actors;
    // Started with Z: a story scene only if a new cutscene controller runs it and it hides me, moves
    // the story on or brings in actors (a save point, a shop or a chat does none of that). Decided
    // within 5 s, then it stays mine.
    if (global.mp_pre_z)
    {
        var zhid = instance_exists(obj_mainchara) && global.mp_pre_vis && !obj_mainchara.visible;
        if (global.mp_classify == 149)
            mp_log("Z check: master " + string(mp_newest_master()) + "/" + string(global.mp_pre_master) + " hid " + string(zhid) + " plot " + string(global.plot) + "/" + string(global.mp_pre_plot) + " actors " + string(mp_actor_count()) + "/" + string(global.mp_pre_actors));
        if (mp_newest_master() > global.mp_pre_master && (zhid || global.plot != global.mp_pre_plot || mp_actor_count() > global.mp_pre_actors))
        {
            global.mp_classify = 0;
            mp_log("started with Z, but a story scene: sharing it");
            return true;
        }
        if (global.mp_classify >= 150)
            global.mp_classify = 0;
        return false;
    }
    // Chapter 1 has no cutscene controller, and some of its scenes (Jevil's) neither move the
    // story nor create actors at first. Two more signs: it started on walking into the room, or
    // it's still going after 5 s without the player having pressed Z on anything to start it.
    if (global.mp_pre_entry || global.mp_classify >= 150)
        strong = true;
    if (!strong && instance_exists(obj_mainchara))
    {
        if (global.mp_pre_vis && !obj_mainchara.visible)
            strong = true;
        if (point_distance(obj_mainchara.x, obj_mainchara.y, global.mp_pre_mx, global.mp_pre_my) > 6)
            strong = true;
    }
    if (strong)
    {
        global.mp_classify = 0;
        return true;
    }
    return false;
}

// Cutscene actors / markers in the room (and party members told to stop following).
function mp_actor_count()
{
    var n = instance_number(obj_marker);
    var ac = asset_get_index("obj_actor");
    if (ac >= 0)
        n += instance_number(ac);
    with (obj_caterpillarchara)
    {
        if (variable_instance_exists(id, "follow") && follow == 0)
            n += 1;
    }
    return n;
}

// An enemy was touched: the "!" before a battle (interact goes up like in a cutscene, and
// the battle itself only appears a little later).
function mp_battle_starting()
{
    return instance_exists(obj_testoverworldenemy) || global.mp_battle_pulled;
}

// Dialogue choices inside a shared cutscene follow the leader.
// Returns -1 while still waiting, otherwise the choice to use.
function mp_choice_follow(localchoice)
{
    if (!mp_on() || global.mp_sstate != 2)
        return localchoice;
    var seq = global.mp_choice_seq;
    if (ds_map_exists(global.mp_choices, seq))
    {
        global.mp_choice_seq += 1;
        return ds_map_find_value(global.mp_choices, seq);
    }
    return -1;
}

// Leader reports a choice it made.
function mp_choice_made(val)
{
    if (!mp_on())
        return;
    // The host, in someone else's scene: the answer is the host's, sent to the scene's leader.
    if (mp_host_picks_here())
    {
        if (global.mp_vote_pass)
            return; // (the leader's answer, taken here: nothing to send)
        mp_begin(65);
        mp_ws8(val);
        mp_send();
        global.mp_hp_sent_t = current_time;
        global.mp_mir_choice = -1;
        mp_log("choice: picked " + string(val) + " for " + global.mp_pname[global.mp_slead] + "'s scene");
        return;
    }
    if (global.mp_sstate != 1)
        return;
    // Picked on my own while the host watches (its answer didn't come in time): an answer of the
    // host's arriving late belongs to this question, not to the next one.
    if (!global.mp_hp_taking && mp_host_watching_me())
        global.mp_hp_late_until = current_time + 15000;
    global.mp_hp_taking = false;
    mp_begin(32);
    mp_wu16(global.mp_choice_seq);
    mp_ws8(val);
    mp_send();
    global.mp_choice_seq += 1;
}

function mp_status_line()
{
    if (!mp_on())
        return "";
    if (global.mp_enc_waiting)
        return mp_timing_status();
    if (global.mp_join_target >= 0)
        return "Press Z to join " + global.mp_pname[global.mp_join_target] + "'s fight";
    if (global.mp_dlg_battle_wait != "")
        return global.mp_dlg_battle_wait;
    var bs = mp_battle_status();
    if (bs != "")
        return bs;
    if (global.mp_sstate == 3)
        return "Joining " + global.mp_pname[global.mp_slead] + "...";
    if (mp_vote_active())
        return mp_vote_status();
    if ((global.mp_sstate == 2 || global.mp_sstate == 5) && instance_exists(obj_choicer_neo) && !mp_host_picks_here())
        return (mp_host_in_scene_of(global.mp_slead) ? global.mp_pname[0] : global.mp_pname[global.mp_slead]) + " is choosing...";
    if (global.mp_sstate == 1 && instance_exists(obj_choicer_neo) && mp_host_watching_me())
        return global.mp_pname[0] + " is choosing...";
    return "";
}

// Prepended to obj_choicer_neo's Step: followers take the leader's answer.
function mp_choice_step()
{
    if (!variable_global_exists("mp_inited") || !mp_on())
        return;
    if (mp_host_picks_here())
    {
        // The host's own choice; but should the leader's answer come first (it picks alone when
        // the host's doesn't come in 30 s), the host's game takes that one, so both go the same way.
        global.mp_vote_pass = true;
        if (global.mp_sstate == 5)
            mp_mirror_choice_step();
        else if (canchoose == 1 && choiced == 0)
        {
            var hc = mp_choice_follow(-1);
            if (hc >= 0)
            {
                mp_log("choice: the leader answered first: " + string(hc));
                mychoice = hc;
                event_user(0);
            }
        }
        global.mp_vote_pass = false;
        return;
    }
    mp_vote_step();
    if (global.mp_sstate == 1)
    {
        if (mp_vote_active())
            mp_vote_leader_step();
        else
            mp_choice_wait_host();
        return;
    }
    // (The answer, whether the leader's or the vote's, goes through here: no vote of its own.)
    global.mp_vote_pass = true;
    if (global.mp_sstate == 5)
    {
        mp_mirror_choice_step();
        global.mp_vote_pass = false;
        return;
    }
    if (global.mp_sstate == 2 && canchoose == 1 && choiced == 0)
    {
        var c = mp_choice_follow(-1);
        if (c >= 0)
        {
            mychoice = c;
            event_user(0);
        }
    }
    global.mp_vote_pass = false;
}

// Plain text of the dialogue box on screen (control codes removed), or "".
function mp_dialogue_text()
{
    if (!instance_exists(obj_writer))
        return "";
    var src = "";
    with (obj_writer)
    {
        if (variable_instance_exists(id, "mystring") && is_string(mystring))
            src = mystring;
    }
    var out = "";
    var n = string_length(src);
    var i = 1;
    while (i <= n)
    {
        var ch = string_char_at(src, i);
        if (ch == "\\")
            i += 3;
        else if (ch == "^")
            i += 2;
        else
        {
            if (ch == "&" || ch == "#")
                out += "\n";
            // (The writer indents a wrapped line under "* " with "||".)
            else if (ch == "|")
                out += " ";
            else if (ch != "/" && ch != "%")
                out += ch;
            i += 1;
        }
    }
    return string_copy(out, 1, 300);
}

// ---------------------------------------------------------------- reading cutscenes together
//
// Everyone in a shared cutscene runs it in their own game (or watches a copy of the leader's) and
// everyone turns the pages: whoever presses Z on a box that has finished typing turns it for all.
// Each player sends how many boxes they've gone past. A follower's Z goes to the leader (their count
// one past the leader's box), whose game turns it; every follower follows the leader's count. A box
// still typing when the page is turned finishes at once. A follower more than a box behind (late
// start, slow PC) fast-forwards the boxes in between and runs at double speed until it's caught up.
// Anyone whose text isn't counted (no count heard for 3 s) is ignored.

// A text box that has finished typing and takes Z to go on (checked before its Draw event reads Z).
function mp_dlg_box_waiting()
{
    var w = false;
    with (obj_writer)
    {
        if (halt != 0 && siner > 0 && (!variable_instance_exists(id, "prevent_mash_buffer") || prevent_mash_buffer <= 0))
            w = true;
    }
    return w;
}

// Confirm, as the text box reads it (Z or Enter, whatever they're bound to).
function mp_dlg_confirm()
{
    return global.input_pressed[4] || global.input_pressed[7];
}

function mp_dlg_counted(i)
{
    return i >= 0 && i < 8 && i != global.mp_myid && global.mp_pconn[i] && global.mp_pdlg_key[i] == global.mp_dlg_key
        && (global.mp_pstate[i] & 2) != 0 && (current_time - global.mp_pdlg_t[i]) <= 3000;
}

// Another player who is still in their own (separate) fight, by name ("" none).
// (Up to 5 minutes, so a fight that never ends can't hold the story up for good.)
function mp_dlg_fighting()
{
    if (!global.mp_open || (current_time - global.mp_dlg_lead_t) > 300000)
        return "";
    for (var i = 0; i < 8; i++)
    {
        if (i != global.mp_myid && global.mp_pconn[i] && (global.mp_pstate[i] & 1) != 0)
            return global.mp_pname[i];
    }
    return "";
}

// The end of a cutscene I watched, after the fade-out (mp_cs_end_fade_tick).
function mp_cs_end_apply(rm2, ex, ey, edz, from)
{
    global.mp_fade = 1;
    if (global.mp_sstate == 5)
    {
        mp_mirror_end(rm2, ex, ey, edz, from);
        return;
    }
    global.mp_watch_text = "";
    global.interact = 0;
    global.mp_sstate = 0;
    global.mp_slead = -1;
    mp_vars_apply_queue();
    with (obj_mainchara)
        visible = 1;
    if (mp_room_ok(rm2) && !mp_credits_running())
    {
        global.mp_warp_mus = from;
        global.mp_warp_reenter = mp_dz_take(edz) || (rm2 == room && global.plot > global.mp_room_plot);
        mp_warp(rm2, ex, ey, 0);
    }
}

// Every frame: a watched cutscene's end fades the screen out over about a third of a second, then
// moves me. (Dropped if something else took me out of watching meanwhile, a battle pull say.)
function mp_cs_end_fade_tick()
{
    if (!variable_global_exists("mp_end_fade") || !is_array(global.mp_end_fade))
        return;
    var f = global.mp_end_fade;
    if (global.mp_sstate < 3 || global.mp_sstate > 5 || global.mp_slead != f[4])
    {
        global.mp_end_fade = -1;
        global.mp_end_fade_a = 0;
        return;
    }
    global.mp_end_fade_a = min(1, global.mp_end_fade_a + 0.12);
    if (global.mp_end_fade_a < 1)
        return;
    global.mp_end_fade = -1;
    global.mp_end_fade_a = 0;
    mp_cs_end_apply(f[0], f[1], f[2], f[3], f[4]);
}

// After input sampling, every frame.
function mp_dlg_input()
{
    global.mp_dlg_battle_wait = "";
    // Battles keep their own pace (turn sync), so their text never waits on anyone here.
    var inscene = (global.mp_sstate == 1 || global.mp_sstate == 2 || global.mp_sstate == 5) && !mp_in_battle_scene();
    if (!inscene)
    {
        mp_dlg_speed(false);
        // Out of it: say so, so my count can't hold anyone up in their next cutscene.
        if (global.mp_dlg_key != -1)
        {
            global.mp_dlg_key = -1;
            mp_dlg_send();
        }
        // A cutscene is only shared once it's recognised as story (up to 5 s in), so count the
        // boxes from its very start: whoever is pulled in later fast-forwards to the same box.
        if (global.mp_sstate == 0 && global.interact != 0 && !mp_in_battle_scene())
        {
            if (global.mp_lock_waiting && mp_dlg_box_waiting())
            {
                // Waiting for the host's go (another scene is on, or someone is fighting).
                global.input_pressed[4] = 0;
                global.input_pressed[7] = 0;
                global.mp_dlg_battle_wait = mp_lock_status();
            }
            else if (mp_dlg_box_waiting() && mp_dlg_confirm())
                global.mp_dlg_pre += 1;
        }
        else
            global.mp_dlg_pre = 0;
        return;
    }
    var lead = global.mp_sstate == 1;
    var key = lead ? global.mp_myid : global.mp_slead;
    if (key != global.mp_dlg_key)
    {
        global.mp_dlg_key = key;
        global.mp_dlg_n = lead ? global.mp_dlg_pre : 0;
        global.mp_dlg_lead_t = current_time;
        global.mp_dlg_pre = 0;
        global.mp_dlg_sent = -1;
        global.mp_dlg_block_since = 0;
        global.mp_dlg_skip_n = -1;
    }
    global.mp_dlg_ready = mp_dlg_box_waiting();
    // X (held) types the box out at once: for everyone on the same box. (Kept for the whole box:
    // X types my own copy out in a frame, and a flag that short could be gone before anyone reads it.)
    if (!global.mp_dlg_ready && global.input_held[5] && instance_exists(obj_writer) && global.mp_dlg_skip_n != global.mp_dlg_n)
    {
        global.mp_dlg_skip_n = global.mp_dlg_n;
        mp_log("cutscene text " + string(global.mp_dlg_n) + ": X held");
    }
    global.mp_dlg_skip = global.mp_dlg_skip_n == global.mp_dlg_n;
    if ((global.mp_dlg_sent != global.mp_dlg_n) || global.mp_dlg_ready_sent != global.mp_dlg_ready || global.mp_dlg_skip_sent != global.mp_dlg_skip || (current_time - global.mp_dlg_sent_t) > 1000)
        mp_dlg_send();
    if (!global.mp_dlg_ready && instance_exists(obj_writer))
    {
        for (var s = 0; s < 8; s++)
        {
            if (mp_dlg_counted(s) && global.mp_pdlg_skip[s] && global.mp_pdlg_n[s] == global.mp_dlg_n)
            {
                global.input_held[5] = 1;
                if (global.mp_dlg_skip_log != global.mp_dlg_n)
                {
                    global.mp_dlg_skip_log = global.mp_dlg_n;
                    mp_log("cutscene text " + string(global.mp_dlg_n) + " typed out: X from " + global.mp_pname[s]);
                }
            }
        }
    }
    // How far the leader is (followers only; -1 when they aren't counted).
    var ln = (!lead && mp_dlg_counted(global.mp_slead)) ? global.mp_pdlg_n[global.mp_slead] : -1;
    // Behind the leader (a slower PC, a late start, the window in the background): the walking
    // and animation between boxes run at double speed until I'm on their box again.
    mp_dlg_speed(global.mp_sstate == 2 && (ln > global.mp_dlg_n + 1 || (ln > global.mp_dlg_n && !global.mp_dlg_ready && !instance_exists(obj_writer))));
    if (lead)
    {
        for (var j = 0; j < 8; j++)
            if (mp_dlg_counted(j) && global.mp_pdlg_n[j] == global.mp_dlg_n + 1)
                ln = global.mp_dlg_n + 1;
    }
    if (!global.mp_dlg_ready)
    {
        // Someone already turned this page: finish typing it at once, the way X does, and follow.
        if (ln > global.mp_dlg_n && instance_exists(obj_writer))
            global.input_held[5] = 1;
        // (Z does nothing to a box that is still typing, but a box that finishes typing during this
        // frame would take it and close without it being counted: hold it back until it's ready.)
        if (instance_exists(obj_writer))
        {
            global.input_pressed[4] = 0;
            global.input_pressed[7] = 0;
        }
        global.mp_dlg_block_since = 0;
        return;
    }
    var z = mp_dlg_confirm();
    // Someone else is still in their own fight (separate fights): the scene waits for them at this
    // box, for everyone in it (they come along when it's over and catch up), so nobody misses it.
    var fighting = mp_dlg_fighting();
    if (fighting != "")
    {
        global.input_pressed[4] = 0;
        global.input_pressed[7] = 0;
        global.mp_dlg_battle_wait = fighting + " is in a fight: the scene goes on when it's over";
        return;
    }
    if (!lead)
    {
        if (ln > global.mp_dlg_n)
        {
            // Someone turned the page (the leader, or anyone through the leader): so do I.
            mp_dlg_next(" (leader)");
            return;
        }
        // Anyone may turn the page: my count goes to the leader, whose game turns it for everyone.
        if (z)
            mp_dlg_next("");
        return;
    }
    // Leader: another player pressed Z on the box I'm on (their count is one past mine): turn it.
    // (Only from the same box: a count that is off by more, from a box only one game showed,
    // never skips my text.)
    for (var i = 0; i < 8; i++)
    {
        if (mp_dlg_counted(i) && global.mp_pdlg_n[i] == global.mp_dlg_n + 1)
        {
            mp_dlg_next(" (" + global.mp_pname[i] + ")");
            return;
        }
    }
    if (z)
        mp_dlg_next("");
}

// Double game speed on/off (Deltarune runs at 30 frames a second).
function mp_dlg_speed(fast)
{
    if (fast == global.mp_dlg_fast)
        return;
    global.mp_dlg_fast = fast;
    if (fast)
    {
        global.mp_dlg_base_fps = game_get_speed(gamespeed_fps);
        game_set_speed(global.mp_dlg_base_fps * 2, gamespeed_fps);
        mp_log("cutscene: behind the leader, double speed");
    }
    else
    {
        game_set_speed(global.mp_dlg_base_fps, gamespeed_fps);
        mp_log("cutscene: caught up, normal speed");
    }
}

// Go past the text box on screen (and tell the others).
function mp_dlg_next(why)
{
    global.input_pressed[4] = 1;
    global.mp_dlg_n += 1;
    global.mp_dlg_block_since = 0;
    mp_log("cutscene text " + string(global.mp_dlg_n) + why);
    mp_dlg_send();
}

function mp_dlg_send()
{
    global.mp_dlg_sent = global.mp_dlg_n;
    global.mp_dlg_ready_sent = global.mp_dlg_ready;
    global.mp_dlg_skip_sent = global.mp_dlg_skip;
    global.mp_dlg_sent_t = current_time;
    mp_begin(60);
    mp_wu8(global.mp_dlg_key < 0 ? 255 : global.mp_dlg_key);
    mp_wu16(global.mp_dlg_n);
    // (bit 1: X held on this box, so everyone's copy of it is typed out at once)
    mp_wu8((global.mp_dlg_ready ? 1 : 0) | (global.mp_dlg_skip ? 2 : 0));
    mp_send();
}

function mp_dlg_recv(from, b)
{
    var key = buffer_read(b, buffer_u8);
    var n = buffer_read(b, buffer_u16);
    var ready = buffer_read(b, buffer_u8);
    if (from < 0 || from >= 8)
        return;
    global.mp_pdlg_ready[from] = ready & 1;
    global.mp_pdlg_skip[from] = (ready & 2) != 0;
    global.mp_pdlg_key[from] = key;
    global.mp_pdlg_n[from] = n;
    global.mp_pdlg_t[from] = current_time;
}

// obj_classscene's Create (Chapter 1): at plot 2, the state its con 10 leaves (Alphys at her desk to
// talk to, the door closed and readable), at con 11 like the game after that talk.
function mp_classroom_restore()
{
    if (global.plot != 2 || con != 0)
        return;
    alphys = instance_create(50, 50 + sprite_get_height(spr_alphysd), obj_npc_facing);
    doorsolid = instance_create(236, 52, obj_solidblock);
    with (doorsolid)
        image_xscale = 2;
    door_readable = instance_create(244, 51, obj_readable_room1);
    with (door)
        depth = 500000;
    con = 11;
    if (variable_global_exists("mp_inited"))
        mp_log("classroom: put back as after Alphys's talk");
}

// ---------------------------------------------------------------- the host makes the choices

// In a shared scene, the answers to the game's questions are the host's: the host picks on its own
// copy of the choice box, the scene's leader takes that answer (and passes it on to everyone as
// before). Nobody else can pick. A scene without the host in it is the leader's to answer.

// I'm the host, watching or following someone else's scene, with a choice box up.
function mp_host_picks_here()
{
    return mp_on() && global.mp_role == 1 && !global.mp_vote && (global.mp_sstate == 2 || global.mp_sstate == 5) && global.mp_slead > 0 && instance_exists(obj_choicer_neo);
}

// The host is in this room in a scene (mine, when I'm leading one).
function mp_host_in_scene_of(pid)
{
    return global.mp_pconn[0] && global.mp_proom[0] == room && (global.mp_pstate[0] & 2) != 0;
}

function mp_host_watching_me()
{
    return global.mp_role != 1 && !global.mp_vote && global.mp_sstate == 1 && mp_host_in_scene_of(global.mp_myid);
}

// obj_choicer_neo's Step in the leader's game while the host is in the scene: no answer of my own;
// the host's, when it comes (or mine after 30 seconds, should the host's never come).
function mp_choice_wait_host()
{
    if (!variable_instance_exists(id, "mp_born"))
        mp_born = current_time;
    if (!mp_host_watching_me() || (current_time - mp_born) > 30000)
        return;
    if (canchoose == 1 && choiced == 0 && global.mp_hp_val >= 0 && global.mp_hp_t >= (mp_born - 5000))
    {
        mychoice = global.mp_hp_val;
        global.mp_hp_val = -1;
        global.mp_hp_taking = true;
        event_user(0);
        global.mp_hp_taking = false;
        return;
    }
    for (var i = 0; i < 10; i++)
    {
        global.input_pressed[i] = 0;
        global.input_held[i] = 0;
    }
}

// ---------------------------------------------------------------- NPC talk, seen by everyone

// Talking to someone on my own (no shared scene): the others see the text in a bubble over me,
// as I read it, without being stopped themselves.
function mp_talk_tick()
{
    var t = "";
    if (global.mp_sstate == 0 && global.interact == 1 && !mp_in_battle_scene() && instance_exists(obj_writer))
        t = mp_dialogue_text();
    var fc = (t != "" && instance_exists(obj_face)) ? clamp(global.fc, 0, 255) : 0;
    var fe = clamp(global.fe, 0, 255);
    // (And the box's typing voice: the writer's text sound.)
    var ts = -1;
    if (t != "")
    {
        with (obj_writer)
        {
            if (variable_instance_exists(id, "textsound"))
                ts = textsound;
        }
    }
    var sig = t + "|" + string(fc) + "," + string(fe) + "," + string(ts);
    if (sig != global.mp_talk_sent || (t != "" && (current_time - global.mp_talk_sent_t) > 1000))
    {
        global.mp_talk_sent = sig;
        global.mp_talk_sent_t = current_time;
        mp_begin(66);
        mp_wstr(t);
        mp_wu8(fc);
        mp_wu8(fe);
        mp_ws16(ts);
        mp_send();
    }
}

// obj_mp_ghost's Draw: the talk bubble over a player (world coordinates, above the name tag).
function mp_draw_talk_bubble(pid, cx, ty)
{
    var t = global.mp_ptalk[pid];
    if ((current_time - global.mp_ptalk_t[pid]) > 2500)
        t = "";
    // (Shown in the game's own text box instead: mp_overheard_draw.)
    if (variable_global_exists("mp_ovh_pid") && global.mp_ovh_pid == pid)
        t = "";
    // A quick message (F9 "Say") for 4 s.
    if (t == "" && (current_time - global.mp_pchat_t[pid]) < 4000)
        t = global.mp_pchat[pid];
    // Away in a minigame: say so over where they stand.
    if (t == "" && mp_player_minigame(pid) != "")
        t = "Playing " + mp_player_minigame(pid) + "...";
    if (t == "")
        return;
    t = string_replace_all(string_replace_all(string_replace_all(t, "\r", ""), "\n", " "), "  ", " ");
    var of = draw_get_font();
    if (global.mp_font_small >= 0)
        draw_set_font(global.mp_font_small);
    var ww = 150;
    var lh = string_height("A");
    var tw = min(ww, string_width_ext(t, lh, ww));
    var th = string_height_ext(t, lh, ww);
    var bx = mp_label_x(cx, tw + 8) - (tw / 2) - 4;
    var by = ty - th - 10;
    var vy = camera_get_view_y(view_camera[0]);
    if (by < vy + 2)
        by = vy + 2;
    draw_set_alpha(0.85);
    draw_set_color(c_black);
    draw_rectangle(bx, by, bx + tw + 8, by + th + 6, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
    draw_rectangle(bx, by, bx + tw + 8, by + th + 6, true);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_text_ext(bx + 4, by + 3, t, lh, ww);
    draw_set_font(of);
}

// The game has control of me for something that only concerns me: a slope I'm sliding down
// (Chapter 1's obj_darkslide), the checker path's flash that puts me back at its start (obj_ob_gen).
function mp_local_action()
{
    var o = asset_get_index("obj_darkslide");
    if (o >= 0)
    {
        with (o)
        {
            if (collide == 1)
                return true;
        }
    }
    o = asset_get_index("obj_ob_gen");
    if (o >= 0)
    {
        with (o)
        {
            if (variable_instance_exists(id, "whitecon") && whitecon != 0)
                return true;
        }
    }
    return false;
}

// ---------------------------------------------------------------- minigames

// The minigames every player plays in their own game (the rhythm game, the chefs, the quiz,
// ...): while I play one, the others' figures aren't drawn over it, and they see
// "Playing the rhythm game..." over where I stand and next to my name (message 69).
// (The Chapter 3 board, the Chapter 5 platformer and climbing have their own handling, not listed.)
function mp_minigame_name()
{
    if (!is_array(global.mp_mg_list))
    {
        var names = [
            ["obj_rhythmgame", "the rhythm game"],
            ["obj_chefs_game", "the cooking game"],
            ["obj_quizsequence", "the quiz"],
            ["obj_dw_ch3_teevie_quiz_controller", "the quiz"],
            ["obj_ch3_green_room_racing_game", "the race"],
            ["obj_room_castle_front_race", "the race"],
            ["obj_susiezilla_gamecontroller", "Susiezilla"],
            ["obj_mike_minigame_controller", "Mike's game"],
            ["obj_gerson_shell_pinball", "pinball"],
            ["obj_slashpush_minigame", "a minigame"],
            ["obj_sourdough_minigame", "a minigame"]
        ];
        global.mp_mg_list = [];
        for (var i = 0; i < array_length(names); i++)
        {
            var o = asset_get_index(names[i][0]);
            if (o >= 0 && object_exists(o))
                array_push(global.mp_mg_list, [o, names[i][1]]);
        }
    }
    if (mp_in_battle_scene())
        return "";
    // (Test token fakemg:<from frame>: as if playing the rhythm game from then on.)
    if (global.mp_test != "" && mp_test_arg("fakemg") != "" && variable_global_exists("mp_test_timer") && global.mp_test_timer >= real(mp_test_arg("fakemg")))
        return "the rhythm game";
    for (var j = 0; j < array_length(global.mp_mg_list); j++)
    {
        if (instance_exists(global.mp_mg_list[j][0]))
            return global.mp_mg_list[j][1];
    }
    return "";
}

function mp_minigame_tick()
{
    var m = mp_minigame_name();
    if (m != global.mp_mg || (m != "" && (current_time - global.mp_mg_sent_t) > 2000))
    {
        if (m != global.mp_mg)
            mp_log(m == "" ? "minigame over" : "playing " + m);
        global.mp_mg = m;
        global.mp_mg_sent_t = current_time;
        mp_begin(69);
        mp_wstr(m);
        mp_send();
    }
}

// The minigame player pid is in ("" none; an old word from a player who left or stopped
// answering runs out).
function mp_player_minigame(pid)
{
    if (!global.mp_pconn[pid] || (current_time - global.mp_pmg_t[pid]) > 5000)
        return "";
    return global.mp_pmg[pid];
}

// ---------------------------------------------------------------- voting on scene choices
//
// Host setting (F9, "Scene choices: everyone votes"): in a shared scene everyone in it gets the
// choice box; each player moves their own heart and presses Z to vote (Z again on another answer
// changes it). Everyone sees the votes in the status line. The scene's leader counts them once
// all are in, or 15 s after the first: the most votes wins, a tie goes to the host's vote, then
// the leader's. The answer then goes out as the leader's choice always did (message 32).

// Who is in the scene with me (me included): players in this room in a scene.
function mp_vote_voters()
{
    var a = [global.mp_myid];
    for (var i = 0; i < 8; i++)
    {
        if (i != global.mp_myid && global.mp_pconn[i] && global.mp_proom[i] == room && (global.mp_pstate[i] & 2) != 0)
            array_push(a, i);
    }
    return a;
}

function mp_vote_active()
{
    if (!mp_on() || !global.mp_vote || !instance_exists(obj_choicer_neo))
        return false;
    if (global.mp_sstate != 1 && global.mp_sstate != 2 && global.mp_sstate != 5)
        return false;
    return array_length(mp_vote_voters()) >= 2;
}

// obj_choicer_neo's confirm (core.hook): true holds the answer back as my vote.
function mp_vote_cast(val)
{
    if (global.mp_vote_pass || !mp_vote_active())
        return false;
    if (global.mp_vote_v[global.mp_myid] != val || global.mp_vote_vt[global.mp_myid] < mp_born_of_choice())
    {
        global.mp_vote_v[global.mp_myid] = val;
        global.mp_vote_vt[global.mp_myid] = current_time;
        mp_begin(57);
        mp_ws8(val);
        mp_wu8(1);
        mp_send();
        mp_log("vote: mine " + string(val));
    }
    return true;
}

// When the choice box on screen appeared (less a margin: a vote can come a moment before it).
function mp_born_of_choice()
{
    var t = current_time;
    with (obj_choicer_neo)
    {
        if (variable_instance_exists(id, "mp_vborn"))
            t = mp_vborn;
    }
    return t - 2000;
}

function mp_vote_recv(from, val, final)
{
    if (final)
    {
        global.mp_vote_v[from] = val;
        global.mp_vote_vt[from] = current_time;
        mp_log("vote: " + global.mp_pname[from] + " " + string(val));
    }
    else
    {
        global.mp_vote_c[from] = val;
        global.mp_vote_ct[from] = current_time;
    }
}

// obj_choicer_neo's Step, anyone voting: my cursor goes out as I move it.
function mp_vote_step()
{
    if (!variable_instance_exists(id, "mp_vborn"))
    {
        mp_vborn = current_time;
        mp_vsent = -2;
    }
    if (!mp_vote_active() || mychoice == mp_vsent)
        return;
    mp_vsent = mychoice;
    global.mp_vote_c[global.mp_myid] = mychoice;
    global.mp_vote_ct[global.mp_myid] = current_time;
    mp_begin(57);
    mp_ws8(mychoice);
    mp_wu8(0);
    mp_send();
}

// The scene leader's obj_choicer_neo Step: counts the votes, plays the winner.
function mp_vote_leader_step()
{
    if (canchoose != 1 || choiced != 0)
        return;
    var since = mp_vborn - 2000;
    var who = mp_vote_voters();
    var n = array_length(who);
    var got = 0;
    var first = -1;
    var counts = array_create(4, 0);
    for (var k = 0; k < n; k++)
    {
        var p = who[k];
        if (global.mp_vote_vt[p] >= since && global.mp_vote_v[p] >= 0 && global.mp_vote_v[p] < 4)
        {
            got += 1;
            counts[global.mp_vote_v[p]] += 1;
            if (first < 0 || global.mp_vote_vt[p] < first)
                first = global.mp_vote_vt[p];
        }
    }
    if (got == 0 || (got < n && (current_time - first) < 15000))
        return;
    var best = 0;
    for (var o = 0; o < 4; o++)
        best = max(best, counts[o]);
    var res = -1;
    // Ties: the host's vote, then mine, then the first answer.
    var prefer = [0, global.mp_myid];
    for (var q = 0; q < 2 && res < 0; q++)
    {
        var pv = prefer[q];
        if (global.mp_vote_vt[pv] >= since && global.mp_vote_v[pv] >= 0 && global.mp_vote_v[pv] < 4 && counts[global.mp_vote_v[pv]] == best)
            res = global.mp_vote_v[pv];
    }
    for (var o2 = 0; o2 < 4 && res < 0; o2++)
    {
        if (counts[o2] == best)
            res = o2;
    }
    mp_log("vote: " + string(got) + " of " + string(n) + " votes, answer " + string(res));
    mychoice = res;
    global.mp_vote_pass = true;
    event_user(0);
    global.mp_vote_pass = false;
}

// "Vote (Z): Host: Right (voted), P2: Left"
function mp_vote_status()
{
    var who = mp_vote_voters();
    var since = mp_born_of_choice();
    var t = "Vote (Z): ";
    for (var k = 0; k < array_length(who); k++)
    {
        var p = who[k];
        var voted = global.mp_vote_vt[p] >= since && global.mp_vote_v[p] >= 0;
        var cv = voted ? global.mp_vote_v[p] : ((global.mp_vote_ct[p] >= since) ? global.mp_vote_c[p] : -1);
        var nm = (cv >= 0 && cv < 4) ? string_replace_all(string_replace_all(global.choicemsg[cv], "#", ""), "&", " ") : "...";
        t += (k > 0 ? ", " : "") + global.mp_pname[p] + ": " + nm + (voted ? " (voted)" : "");
    }
    return t;
}

// Someone in my room is talking to an NPC on their own: I hear it too. Their text shows in the
// game's own text box (scr_dbox, its font, placed as the game places it for me), typing out as it
// does, while I keep walking. Not over my own text box, menu, fight, scene or minigame.
// (Called from obj_mp_mirror's Draw, in front of the room.)
function mp_overheard_pick()
{
    var best = -1;
    var bt = 0;
    if (!mp_on() || global.mp_sstate != 0 || mp_in_battle_scene() || global.interact != 0 || instance_exists(obj_writer) || global.mp_mg != "" || !instance_exists(obj_mainchara))
        return -1;
    for (var i = 0; i < 8; i++)
    {
        if (i == global.mp_myid || !global.mp_pconn[i] || global.mp_proom[i] != room || global.mp_ptalk[i] == "")
            continue;
        if ((current_time - global.mp_ptalk_t[i]) > 2500)
            continue;
        if (global.mp_ptalk_t[i] > bt)
        {
            bt = global.mp_ptalk_t[i];
            best = i;
        }
    }
    return best;
}

function mp_overheard_draw()
{
    if (!variable_global_exists("mp_ovh_pid"))
    {
        global.mp_ovh_pid = -1;
        global.mp_ovh_text = "";
        global.mp_ovh_t0 = 0;
        global.mp_ovh_side = 1;
    }
    var p = mp_overheard_pick();
    if (p < 0)
    {
        global.mp_ovh_pid = -1;
        global.mp_ovh_text = "";
        if (variable_global_exists("mp_ovh_face") && instance_exists(global.mp_ovh_face))
            instance_destroy(global.mp_ovh_face);
        return;
    }
    var t = global.mp_ptalk[p];
    if (p != global.mp_ovh_pid || t != global.mp_ovh_text)
    {
        // A new box: typed out again; the side is picked as the game picks it, when the box opens.
        if (p != global.mp_ovh_pid || global.mp_ovh_text == "")
        {
            var lim = (global.darkzone == 1) ? 250 : 130;
            global.mp_ovh_side = (obj_mainchara.y > (camera_get_view_y(view_camera[0]) + lim)) ? 0 : 1;
        }
        global.mp_ovh_pid = p;
        global.mp_ovh_text = t;
        global.mp_ovh_t0 = current_time;
    }
    var f = (global.darkzone == 1) ? 2 : 1;
    // scr_dbox reads the caller's `side` (0 top, 1 bottom); scr_darkbox animates the caller's
    // `cur_jewel` (the corner gems), as on the game's own box.
    side = global.mp_ovh_side;
    if (!variable_instance_exists(id, "cur_jewel"))
        cur_jewel = 0;
    scr_dbox();
    var cx = camera_get_view_x(view_camera[0]);
    var cy = camera_get_view_y(view_camera[0]);
    var tx = cx + (29 * f);
    var ty = cy + ((side == 0) ? (15 * f) : (170 * f));
    // Their face, as the game's own obj_face draws it (its Draw reads global.fc / global.fe: theirs
    // for the moment it draws), and the text after it, as the writer places it.
    var fc = variable_global_exists("mp_ptalk_fc") ? global.mp_ptalk_fc[p] : 0;
    if (fc != 0)
    {
        if (!variable_global_exists("mp_ovh_face") || !instance_exists(global.mp_ovh_face))
        {
            var ofc0 = global.fc;
            global.fc = fc;
            global.mp_ovh_face = instance_create_depth(tx + (8 * f), ty + (5 * f), depth, obj_face);
            global.fc = ofc0;
            global.mp_ovh_face.visible = 0;
        }
        var fo = global.mp_ovh_face;
        fo.x = tx + (8 * f);
        fo.y = ty + (5 * f);
        var ofc = global.fc;
        var ofe = global.fe;
        global.fc = fc;
        global.fe = global.mp_ptalk_fe[p];
        with (fo)
            event_perform(ev_draw, 0);
        global.fc = ofc;
        global.fe = ofe;
        tx += 58 * f;
    }
    else if (variable_global_exists("mp_ovh_face") && instance_exists(global.mp_ovh_face))
        instance_destroy(global.mp_ovh_face);
    var n = min(string_length(t), floor((current_time - global.mp_ovh_t0) / 33) + 1);
    // The typing voice, as the writer plays it: a letter at a time (not for spaces and punctuation),
    // the sound cut and played again.
    if (!variable_global_exists("mp_ovh_n") || global.mp_ovh_t0 != global.mp_ovh_nt)
    {
        global.mp_ovh_n = 0;
        global.mp_ovh_nt = global.mp_ovh_t0;
    }
    var snd = (variable_global_exists("mp_ptalk_snd")) ? global.mp_ptalk_snd[p] : -1;
    if (n > global.mp_ovh_n)
    {
        var c = string_char_at(t, n);
        if (snd >= 0 && audio_exists(snd) && string_pos(c, " \n^!.?,:/|*") == 0)
        {
            audio_stop_sound(snd);
            snd_play(snd);
            if (global.mp_ovh_n == 0 || n <= 3)
                mp_log("overheard box: " + global.mp_pname[p] + "'s, voice " + audio_get_name(snd) + ", face " + string(global.mp_ptalk_fc[p]));
        }
        global.mp_ovh_n = n;
    }
    var of = draw_get_font();
    scr_84_set_draw_font((f == 2) ? "mainbig" : "main");
    draw_set_color(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    // Letter by letter on the writer's grid (16 px a letter and 36 a line in the Dark World, 8
    // and 18 in the Light World), wrapping where the box ends as the writer does.
    var hs = 8 * f;
    var vs = (f == 2) ? 36 : 18;
    var maxx = cx + ((f == 2) ? 590 : 300);
    var lx = tx;
    var ly = ty;
    for (var i = 1; i <= n; i++)
    {
        var ch = string_char_at(t, i);
        if (ch == "\n")
        {
            lx = tx;
            ly += vs;
            continue;
        }
        if (lx + hs > maxx)
        {
            lx = tx + (2 * hs);
            ly += vs;
        }
        draw_text(lx, ly, ch);
        lx += hs;
    }
    draw_set_font(of);
}

// The number of a scene in room rm (mine or one I watch) since I came into it: a scene in parts
// sends its next part with a higher number than the friends had (mp_pull_tick).
function mp_cs_part_next(rm)
{
    if (global.mp_cs_part_room != rm)
    {
        global.mp_cs_part_room = rm;
        global.mp_cs_part = 0;
    }
    global.mp_cs_part += 1;
    return global.mp_cs_part;
}
