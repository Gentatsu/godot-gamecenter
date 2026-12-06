// Game Center for Godot 4.7 (GDExtension). MIT with Attribution, Copyright (c) 2026 Onibaku Ltd.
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

class GodotGameCenter : public Object {
	GDCLASS(GodotGameCenter, Object);

	// Completion handlers can arrive on any queue; signals go out on the main (Godot) thread.
	void emit_main(const StringName &sig, const Variant &a, const Variant &b, const Variant &c = Variant()) {
		ObjectID id(get_instance_id());
		bool three = c.get_type() != Variant::NIL;
		StringName s = sig;
		Variant va = a, vb = b, vc = c; // copies: blocks must not capture the references
		dispatch_async(dispatch_get_main_queue(), ^{
			Object *obj = ObjectDB::get_instance(id);
			if (!obj) return;
			if (three) obj->emit_signal(s, va, vb, vc);
			else obj->emit_signal(s, va, vb);
		});
	}

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("authenticate"), &GodotGameCenter::authenticate);
		ClassDB::bind_method(D_METHOD("is_authenticated"), &GodotGameCenter::is_authenticated);
		ClassDB::bind_method(D_METHOD("player_alias"), &GodotGameCenter::player_alias);
		ClassDB::bind_method(D_METHOD("submit_score", "board_id", "score"), &GodotGameCenter::submit_score);
		ClassDB::bind_method(D_METHOD("report_achievement", "achievement_id", "percent"), &GodotGameCenter::report_achievement, DEFVAL(100.0));
		ClassDB::bind_method(D_METHOD("show_dashboard"), &GodotGameCenter::show_dashboard);
		ClassDB::bind_method(D_METHOD("credit"), &GodotGameCenter::credit);
		ADD_SIGNAL(MethodInfo("authenticated", PropertyInfo(Variant::BOOL, "success"), PropertyInfo(Variant::STRING, "alias"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("score_submitted", PropertyInfo(Variant::STRING, "board_id"), PropertyInfo(Variant::STRING, "error")));
		ADD_SIGNAL(MethodInfo("achievement_reported", PropertyInfo(Variant::STRING, "achievement_id"), PropertyInfo(Variant::STRING, "error")));
	}

public:
	void authenticate() {
		GKLocalPlayer *lp = GKLocalPlayer.localPlayer;
		if (lp.isAuthenticated) {
			emit_main("authenticated", true, gd(lp.alias), String());
			return;
		}
		ObjectID id(get_instance_id());
		lp.authenticateHandler = ^(UIViewController *login, NSError *error) {
			if (login) {
				[top_view_controller() presentViewController:login animated:YES completion:nil];
				return;
			}
			if (GodotGameCenter *gc = Object::cast_to<GodotGameCenter>(ObjectDB::get_instance(id))) {
				GKLocalPlayer *p = GKLocalPlayer.localPlayer;
				gc->emit_main("authenticated", (bool)p.isAuthenticated, gd(p.isAuthenticated ? p.alias : nil), err(error));
			}
		};
	}

	bool is_authenticated() { return GKLocalPlayer.localPlayer.isAuthenticated; }

	String player_alias() { return is_authenticated() ? gd(GKLocalPlayer.localPlayer.alias) : String(); }

	void submit_score(const String &board_id, int64_t score) {
		if (!is_authenticated()) {
			emit_main("score_submitted", board_id, String("not authenticated"));
			return;
		}
		String board = board_id; // blocks must not capture the reference
		[GKLeaderboard submitScore:(NSInteger)score context:0 player:GKLocalPlayer.localPlayer
				leaderboardIDs:@[ ns(board_id) ] completionHandler:^(NSError *error) {
					emit_main("score_submitted", board, err(error));
				}];
	}

	void report_achievement(const String &achievement_id, double percent) {
		if (!is_authenticated()) {
			emit_main("achievement_reported", achievement_id, String("not authenticated"));
			return;
		}
		GKAchievement *a = [[GKAchievement alloc] initWithIdentifier:ns(achievement_id)];
		a.percentComplete = percent;
		a.showsCompletionBanner = YES;
		String ach = achievement_id;
		[GKAchievement reportAchievements:@[ a ] withCompletionHandler:^(NSError *error) {
			emit_main("achievement_reported", ach, err(error));
		}];
	}

	void show_dashboard() {
		if (is_authenticated()) [GKAccessPoint.shared triggerAccessPointWithHandler:^{}];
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
