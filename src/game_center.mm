// Game Center for Godot 4.7 (GDExtension). MIT licence, Copyright (c) 2026 Onibaku Ltd.
// On macOS this builds as an empty stub so desktop runs load cleanly; the singleton exists only on iOS.
#include <TargetConditionals.h>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

#if TARGET_OS_IOS
#import <GameKit/GameKit.h>
#import <UIKit/UIKit.h>
#endif

using namespace godot;

#if TARGET_OS_IOS

static NSString *ns(const String &s) { return [NSString stringWithUTF8String:s.utf8().get_data()]; }
static String gd(NSString *s) { return s ? String::utf8(s.UTF8String) : String(); }
static String err(NSError *e) { return e ? gd(e.localizedDescription) : String(); }

static UIViewController *top_view_controller() {
	UIWindow *window = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) continue;
		for (UIWindow *w in ((UIWindowScene *)scene).windows) {
			if (w.isKeyWindow || !window) window = w;
		}
	}
	UIViewController *vc = window.rootViewController;
	while (vc.presentedViewController) vc = vc.presentedViewController;
	return vc;
}

// Dismisses Apple's Game Center sheet when the player taps Done.
@interface GGCSheetCloser : NSObject <GKGameCenterControllerDelegate>
@end
@implementation GGCSheetCloser
- (void)gameCenterViewControllerDidFinish:(GKGameCenterViewController *)vc {
	[vc dismissViewControllerAnimated:YES completion:nil];
}
@end
static GGCSheetCloser *sheet_closer = [GGCSheetCloser new];

static void present_sheet(GKGameCenterViewController *vc) {
	vc.gameCenterDelegate = sheet_closer;
	[top_view_controller() presentViewController:vc animated:YES completion:nil];
}

class GodotGameCenter : public Object {
	GDCLASS(GodotGameCenter, Object);

	// Completion handlers can arrive on any queue; signals go out on the main (Godot) thread.
	void emit_main(const StringName &sig, const Array &args) {
		ObjectID id(get_instance_id());
		Array call = args.duplicate(); // copy: blocks must not capture the reference
		call.push_front(sig);
		dispatch_async(dispatch_get_main_queue(), ^{
			if (Object *obj = ObjectDB::get_instance(id)) obj->callv("emit_signal", call);
		});
	}

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("authenticate"), &GodotGameCenter::authenticate);
		ClassDB::bind_method(D_METHOD("is_authenticated"), &GodotGameCenter::is_authenticated);
		ClassDB::bind_method(D_METHOD("player_alias"), &GodotGameCenter::player_alias);
		ClassDB::bind_method(D_METHOD("submit_score", "board_id", "score"), &GodotGameCenter::submit_score);
		ClassDB::bind_method(D_METHOD("load_player_score", "board_id"), &GodotGameCenter::load_player_score);
		ClassDB::bind_method(D_METHOD("report_achievement", "achievement_id", "percent"), &GodotGameCenter::report_achievement, DEFVAL(100.0));
		ClassDB::bind_method(D_METHOD("load_achievements"), &GodotGameCenter::load_achievements);
		ClassDB::bind_method(D_METHOD("reset_achievements"), &GodotGameCenter::reset_achievements);
		ClassDB::bind_method(D_METHOD("show_dashboard"), &GodotGameCenter::show_dashboard);
		ClassDB::bind_method(D_METHOD("show_leaderboard", "board_id"), &GodotGameCenter::show_leaderboard);
		ClassDB::bind_method(D_METHOD("show_achievements"), &GodotGameCenter::show_achievements);
		ClassDB::bind_method(D_METHOD("set_access_point", "visible", "corner"), &GodotGameCenter::set_access_point, DEFVAL("top_left"));
		ClassDB::bind_method(D_METHOD("fetch_identity_signature"), &GodotGameCenter::fetch_identity_signature);
		ClassDB::bind_method(D_METHOD("credit"), &GodotGameCenter::credit);
		ADD_SIGNAL(MethodInfo("authenticated", PropertyInfo(Variant::BOOL, "success"), PropertyInfo(Variant::STRING, "alias"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("score_submitted", PropertyInfo(Variant::STRING, "board_id"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("player_score_loaded", PropertyInfo(Variant::STRING, "board_id"), PropertyInfo(Variant::INT, "score"), PropertyInfo(Variant::INT, "rank"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("achievement_reported", PropertyInfo(Variant::STRING, "achievement_id"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("achievements_loaded", PropertyInfo(Variant::DICTIONARY, "progress"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("achievements_reset", PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("identity_signature_fetched", PropertyInfo(Variant::DICTIONARY, "identity"), PropertyInfo(Variant::STRING, "error")));
	}

public:
	void authenticate() {
		GKLocalPlayer *lp = GKLocalPlayer.localPlayer;
		if (lp.isAuthenticated) {
			emit_main("authenticated", Array::make(true, gd(lp.alias), String()));
			return;
		}
		lp.authenticateHandler = ^(UIViewController *login, NSError *error) {
			if (login) {
				[top_view_controller() presentViewController:login animated:YES completion:nil];
				return;
			}
			GKLocalPlayer *p = GKLocalPlayer.localPlayer;
			emit_main("authenticated", Array::make((bool)p.isAuthenticated, gd(p.isAuthenticated ? p.alias : nil), err(error)));
		};
	}

	bool is_authenticated() { return GKLocalPlayer.localPlayer.isAuthenticated; }

	String player_alias() { return is_authenticated() ? gd(GKLocalPlayer.localPlayer.alias) : String(); }

	void submit_score(const String &board_id, int64_t score) {
		String board = board_id; // blocks must not capture the reference
		if (!is_authenticated()) return emit_main("score_submitted", Array::make(board, "not authenticated"));
		[GKLeaderboard submitScore:(NSInteger)score context:0 player:GKLocalPlayer.localPlayer
				leaderboardIDs:@[ ns(board) ] completionHandler:^(NSError *error) {
					emit_main("score_submitted", Array::make(board, err(error)));
				}];
	}

	// Emits player_score_loaded(board_id, score, rank, error); rank 0 means no score on this board yet.
	void load_player_score(const String &board_id) {
		String board = board_id;
		if (!is_authenticated()) return emit_main("player_score_loaded", Array::make(board, 0, 0, "not authenticated"));
		[GKLeaderboard loadLeaderboardsWithIDs:@[ ns(board) ] completionHandler:^(NSArray<GKLeaderboard *> *boards, NSError *error) {
			if (error || boards.count == 0) {
				return emit_main("player_score_loaded", Array::make(board, 0, 0, error ? err(error) : String("no such leaderboard")));
			}
			[boards.firstObject loadEntriesForPlayerScope:GKLeaderboardPlayerScopeGlobal timeScope:GKLeaderboardTimeScopeAllTime
					range:NSMakeRange(1, 1) completionHandler:^(GKLeaderboardEntry *mine, NSArray *, NSInteger, NSError *e) {
						emit_main("player_score_loaded", Array::make(board, mine ? (int64_t)mine.score : 0, mine ? (int64_t)mine.rank : 0, err(e)));
					}];
		}];
	}

	void report_achievement(const String &achievement_id, double percent) {
		String ach = achievement_id;
		if (!is_authenticated()) return emit_main("achievement_reported", Array::make(ach, "not authenticated"));
		GKAchievement *a = [[GKAchievement alloc] initWithIdentifier:ns(ach)];
		a.percentComplete = percent;
		a.showsCompletionBanner = YES;
		[GKAchievement reportAchievements:@[ a ] withCompletionHandler:^(NSError *error) {
			emit_main("achievement_reported", Array::make(ach, err(error)));
		}];
	}

	// Emits achievements_loaded({achievement_id: percent}, error) for every achievement the player has progress on.
	void load_achievements() {
		if (!is_authenticated()) return emit_main("achievements_loaded", Array::make(Dictionary(), "not authenticated"));
		[GKAchievement loadAchievementsWithCompletionHandler:^(NSArray<GKAchievement *> *list, NSError *error) {
			Dictionary progress;
			for (GKAchievement *a in list) progress[gd(a.identifier)] = a.percentComplete;
			emit_main("achievements_loaded", Array::make(progress, err(error)));
		}];
	}

	// For testing: clears the player's achievement progress for this game.
	void reset_achievements() {
		if (!is_authenticated()) return emit_main("achievements_reset", Array::make("not authenticated"));
		[GKAchievement resetAchievementsWithCompletionHandler:^(NSError *error) {
			emit_main("achievements_reset", Array::make(err(error)));
		}];
	}

	void show_dashboard() {
		if (is_authenticated()) present_sheet([[GKGameCenterViewController alloc] initWithState:GKGameCenterViewControllerStateDashboard]);
	}

	void show_leaderboard(const String &board_id) {
		if (!is_authenticated()) return;
		present_sheet([[GKGameCenterViewController alloc] initWithLeaderboardID:ns(board_id)
				playerScope:GKLeaderboardPlayerScopeGlobal timeScope:GKLeaderboardTimeScopeAllTime]);
	}

	void show_achievements() {
		if (is_authenticated()) present_sheet([[GKGameCenterViewController alloc] initWithState:GKGameCenterViewControllerStateAchievements]);
	}

	// The small Game Center badge Apple draws in a corner: top_left, top_right, bottom_left or bottom_right.
	void set_access_point(bool visible, const String &corner) {
		GKAccessPoint *ap = GKAccessPoint.shared;
		if (corner == "top_right") ap.location = GKAccessPointLocationTopTrailing;
		else if (corner == "bottom_left") ap.location = GKAccessPointLocationBottomLeading;
		else if (corner == "bottom_right") ap.location = GKAccessPointLocationBottomTrailing;
		else ap.location = GKAccessPointLocationTopLeading;
		ap.active = visible;
	}

	// Apple's identity-verification signature, for a server to prove who the player is. Emits
	// identity_signature_fetched({public_key_url, signature, salt, timestamp, player_id, team_player_id, game_player_id, alias}, error);
	// signature and salt are base64, timestamp is Apple's milliseconds, player_id is the teamPlayerID Apple signed.
	void fetch_identity_signature() {
		if (!is_authenticated()) return emit_main("identity_signature_fetched", Array::make(Dictionary(), "not authenticated"));
		GKLocalPlayer *lp = GKLocalPlayer.localPlayer;
		[lp fetchItemsForIdentityVerificationSignature:^(NSURL *url, NSData *signature, NSData *salt, uint64_t timestamp, NSError *error) {
			if (error || !url || !signature || !salt) {
				return emit_main("identity_signature_fetched", Array::make(Dictionary(), error ? err(error) : String("no signature")));
			}
			Dictionary out;
			out["public_key_url"] = gd(url.absoluteString);
			out["signature"] = gd([signature base64EncodedStringWithOptions:0]);
			out["salt"] = gd([salt base64EncodedStringWithOptions:0]);
			out["timestamp"] = (int64_t)timestamp;
			out["player_id"] = gd(lp.teamPlayerID);
			out["team_player_id"] = gd(lp.teamPlayerID);
			out["game_player_id"] = gd(lp.gamePlayerID);
			out["alias"] = gd(lp.alias);
			emit_main("identity_signature_fetched", Array::make(out, String()));
		}];
	}

	String credit() { return "Game Center plugin by Onibaku (onibaku.co.uk)"; }
};

static GodotGameCenter *singleton = nullptr;
#endif

static void initialize(ModuleInitializationLevel level) {
#if TARGET_OS_IOS
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(GodotGameCenter);
	singleton = memnew(GodotGameCenter);
	Engine::get_singleton()->register_singleton("GodotGameCenter", singleton);
#endif
}

static void uninitialize(ModuleInitializationLevel level) {
#if TARGET_OS_IOS
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	Engine::get_singleton()->unregister_singleton("GodotGameCenter");
	memdelete(singleton);
#endif
}

extern "C" GDExtensionBool GDE_EXPORT godot_gamecenter_init(GDExtensionInterfaceGetProcAddress p_get_proc_address,
		GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize);
	init_obj.register_terminator(uninitialize);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
