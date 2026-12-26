/// Burmese-first UI strings with an English toggle.
library;

import "engine.dart";

class Strings {
  final bool my;
  const Strings(this.my);

  String pick(String myText, String enText) => my ? myText : enText;

  String get appName => "Mm Kids Code";
  String get home => pick("ပင်မ", "Home");
  String get playground => pick("ကစားကွင်း", "Playground");
  String get projects => pick("ပရောဂျက်များ", "Projects");
  String get lifetime => pick("Lifetime", "Lifetime");
  String get settings => pick("ဆက်တင်", "Settings");

  String get tagline => pick(
    "ဘလောက်တွေ နှိပ်ထည့်ပြီး ကုဒ်ရေးကြစို့!",
    "Tap blocks to add them and code!",
  );
  String get free => pick("အခမဲ့", "FREE");
  String get pro => "PRO";
  String get lessons => pick("သင်ခန်းစာ", "lessons");
  String get completed => pick("ပြီးပါပြီ", "done");
  String get lockedChapter => pick(
    "ဒီအခန်းက Pro ပါ။ Lifetime ဖွင့်ပြီး သင်ခန်းစာအားလုံး ရယူပါ။",
    "This chapter is Pro. Unlock Lifetime for every lesson.",
  );
  String get openLifetime => pick("Lifetime ဖွင့်ရန်", "Open Lifetime");
  String get ecosystemTitle => "Part of the AtuThin Ecosystem";
  String get ecosystemBody => pick(
    "AtuThin မှာ သင်ခန်းစာတွေ အများကြီး အခမဲ့ သင်ယူနိုင်ပါတယ်။",
    "Learn many more lessons free at AtuThin.",
  );
  String get copyLink => pick("လင့်ခ် ကူးရန်", "Copy link");
  String get copied => pick("ကူးပြီးပါပြီ", "Copied");
  String get contentEmpty => pick(
    "သင်ခန်းစာများ မရှိသေးပါ။ ကစားကွင်းမှာ စမ်းကြည့်ပါ။",
    "No lessons loaded yet. Try the Playground.",
  );
  String get streakDays => pick("ဆက်တိုက်ရက်", "day streak");
  String get greeting => pick("မင်္ဂလာပါ၊ ဆက်လေ့လာကြမယ်", "Hello, let's keep learning");
  String get continueLearning => pick("ဆက်လေ့လာရန်", "Continue learning");
  String get startLesson => pick("စရန်", "Start");
  String get allDone => pick("သင်ခန်းစာအားလုံး ပြီးပါပြီ!", "All lessons done!");
  String get weeklyGoal => pick("ဒီအပတ် ပန်းတိုင်", "This week's goal");
  String get chaptersTitle => pick("အခန်းများ", "Chapters");
  String get theme => pick("အရောင်", "Theme");
  String get themeSystem => pick("စနစ်အတိုင်း", "Follow system");
  String get themeLight => pick("အလင်း ပုံစံ", "Light");
  String get themeDark => pick("အမှောင် ပုံစံ", "Dark");

  String get goal => pick("ရည်မှန်းချက်", "Goal");
  String get steps => pick("အဆင့်များ", "Steps");
  String get starterBlocks => pick("အစ ဘလောက်များ", "Starter blocks");
  String get openInEditor => pick("အယ်ဒီတာတွင် ဖွင့်ရန်", "Open in editor");
  String get challenge => pick("စိန်ခေါ်မှု", "Challenge");
  String get checkpoint => pick("စစ်ဆေးမေးခွန်း", "Checkpoint quiz");
  String get correct => pick("မှန်ပါတယ်!", "Correct!");
  String get tryAgain => pick("ထပ်ကြိုးစားပါ", "Try again");
  String get checkpointDone => pick("မေးခွန်း ပြီးပါပြီ", "Quiz done");

  String get run => pick("မောင်းရန်", "Run");
  String get stop => pick("ရပ်ရန်", "Stop");
  String get clearStage => pick("စင်ရှင်းရန်", "Clear stage");
  String get clearProgram => pick("ဘလောက်အားလုံး ဖျက်ရန်", "Clear all blocks");
  String get palette => pick("ဘလောက်များ", "Blocks");
  String get program => pick("သင့်ပရိုဂရမ်", "Your program");
  String get emptyProgram => pick(
    "ဘလောက်တစ်ခု နှိပ်ပြီး ထည့်ပါ။",
    "Tap a block to add it here.",
  );
  String get check => pick("စစ်ဆေးရန်", "Check");
  String get checkPassed => pick(
    "အောင်မြင်ပါတယ်! စိန်ခေါ်မှု ပြီးပါပြီ။",
    "Well done! Challenge complete.",
  );
  String get checkFailed => pick(
    "မပြီးသေးပါ။ အောက်က အချက်တွေ ကြည့်ပြီး ပြင်ပါ။",
    "Not yet. Look at the checks below and fix your blocks.",
  );
  String get cappedMessage => pick(
    "ဘလောက် ၁၀,၀၀၀ ပြည့်လို့ ရပ်လိုက်ပါတယ် (forever အတွက်)။",
    "Stopped at 10,000 blocks (forever safety limit).",
  );
  String get addInside => pick("အထဲထည့်ရန်", "Add inside");
  String get addElse => pick("မဟုတ်ရင် ထည့်ရန်", "Add else blocks");
  String get elseLabel => pick("မဟုတ်ရင်", "else");
  String get editBlock => pick("ဘလောက် ပြင်ရန်", "Edit block");
  String get save => pick("သိမ်းရန်", "Save");
  String get cancel => pick("မလုပ်တော့ပါ", "Cancel");
  String get delete => pick("ဖျက်ရန်", "Delete");
  String get value => pick("တန်ဖိုး", "Value");
  String get text => pick("စာသား", "Text");
  String get variableName => pick("ကိန်းရှင်အမည်", "Variable name");
  String get variables => pick("ကိန်းရှင်များ", "Variables");

  String get saveProject => pick("ပရောဂျက် သိမ်းရန်", "Save project");
  String get projectName => pick("ပရောဂျက်အမည်", "Project name");
  String get noProjects => pick(
    "ပရောဂျက် မရှိသေးပါ။ ကစားကွင်းမှာ ဖန်တီးပြီး သိမ်းပါ။",
    "No projects yet. Build one in the Playground and save it.",
  );
  String get open => pick("ဖွင့်ရန်", "Open");
  String get exportJson => pick("JSON ထုတ်ရန်", "Export JSON");
  String get importJson => pick("JSON ထည့်ရန်", "Import JSON");
  String get importHint => pick(
    "ပရောဂျက် JSON ကို ဒီမှာ ကပ်ထည့်ပါ",
    "Paste project JSON here",
  );
  String get importFailed => pick(
    "JSON ဖတ်မရပါ။ မှန်ကန်တဲ့ ပရောဂျက် JSON ထည့်ပါ။",
    "Could not read that JSON. Paste a valid project JSON.",
  );
  String get exportedTo => pick("ဖိုင်သိမ်းပြီး", "Saved to file");
  String get projectSaved => pick("ပရောဂျက် သိမ်းပြီးပါပြီ", "Project saved");

  String get lifetimeTitle => pick("Lifetime Pro", "Lifetime Pro");
  String get lifetimeBody => pick(
    "တစ်ခါဝယ်ရင် တစ်သက်လုံး သုံးနိုင်ပါတယ်။ အခန်းအားလုံး ပွင့်ပါမယ်။",
    "Pay once, use forever. Every chapter unlocks.",
  );
  String get price => pick("ဈေးနှုန်း", "Price");
  String get deviceCode => pick("စက်ကုဒ်", "Device code");
  String get licenceKey => pick("လိုင်စင်ကီး", "Licence key");
  String get activate => pick("ဖွင့်ရန်", "Activate");
  String get proActive => pick(
    "Pro ပွင့်ပြီးပါပြီ။ ကျေးဇူးတင်ပါတယ်!",
    "Pro is active. Thank you!",
  );
  String get keyInvalid => pick(
    "ကီး မမှန်ပါ။ ပြန်စစ်ပြီး ထည့်ပါ။",
    "That key is not valid. Check it and try again.",
  );
  String get keyWrongDevice => pick(
    "ဒီကီးက တခြားစက်အတွက်ပါ။",
    "That key belongs to a different device.",
  );
  String get buyViaTelegram => pick(
    "Telegram မှာ ဝယ်ရန် စာသား ကူးပါ",
    "Copy buy message for Telegram",
  );
  String get reinstallNote => pick(
    "App ပြန်တပ်ရင် စက်ကုဒ် အသစ် ဖြစ်ပြီး ကီး အသစ် လိုပါမယ်။",
    "Reinstalling creates a new device code and needs a new key.",
  );
  String get oneDeviceNote => pick(
    "ကီးတစ်ခုက စက်တစ်ခုအတွက်ပဲ ဖြစ်ပါတယ်။ မောင်နှမများ တူတဲ့စက်မှာ "
        "အတူ သုံးနိုင်ပါတယ်၊ စက်မတူလျှင် ကီး သီးခြား လိုပါတယ်။",
    "One key works on one device. Siblings can share the same device; "
        "a different device needs its own key.",
  );

  String get language => pick("ဘာသာစကား", "Language");
  String get about => pick("အကြောင်း", "About");
  String get aboutBody => pick(
    "Mm Kids Code သည် အသက် ၇–၁၂ နှစ် ကလေးများအတွက် ဘလောက်ကုဒ် သင်ယူရေး app ဖြစ်ပါတယ်။ အင်တာနက် မလိုပါ၊ အကောင့် မလိုပါ၊ ကြော်ငြာ မပါပါ။",
    "Mm Kids Code teaches block coding to kids aged 7-12. No internet, no account, no ads.",
  );
  String get offlineNote => pick(
    "အချက်အလက်အားလုံး ဒီစက်ထဲမှာပဲ သိမ်းပါတယ်။",
    "Everything is stored only on this device.",
  );

  String categoryLabel(String category) {
    switch (category) {
      case "move":
        return pick("ရွေ့လျားမှု", "Motion");
      case "looks":
        return pick("အသွင်အပြင်", "Looks");
      case "pen":
        return pick("ခဲတံ", "Pen");
      case "control":
        return pick("ထိန်းချုပ်မှု", "Control");
      case "variable":
        return pick("ကိန်းရှင်", "Variables");
      default:
        return category;
    }
  }

  String blockLabel(String type) {
    switch (type) {
      case "move":
        return pick("ရှေ့သို့ ရွေ့", "Move");
      case "turn_right":
        return pick("ညာဘက် လှည့်", "Turn right");
      case "turn_left":
        return pick("ဘယ်ဘက် လှည့်", "Turn left");
      case "goto_xy":
        return pick("နေရာသို့ သွား", "Go to x, y");
      case "set_x":
        return pick("x သတ်မှတ်", "Set x");
      case "set_y":
        return pick("y သတ်မှတ်", "Set y");
      case "glide":
        return pick("ချောချော ရွေ့", "Glide");
      case "bounce_if_edge":
        return pick("အစွန်းထိရင် ပြန်ခုန်", "Bounce if on edge");
      case "say":
        return pick("ပြော", "Say");
      case "wait":
        return pick("စောင့်", "Wait");
      case "show":
        return pick("ပြ", "Show");
      case "hide":
        return pick("ဖျောက်", "Hide");
      case "set_size":
        return pick("အရွယ်အစား သတ်မှတ်", "Set size");
      case "next_costume":
        return pick("ဝတ်စုံ ပြောင်း", "Next costume");
      case "beep":
        return pick("အသံမြည်", "Beep note");
      case "pen_down":
        return pick("ခဲတံ ချ", "Pen down");
      case "pen_up":
        return pick("ခဲတံ မ", "Pen up");
      case "pen_color":
        return pick("ခဲတံအရောင်", "Pen color");
      case "pen_size":
        return pick("ခဲတံအထူ", "Pen size");
      case "clear":
        return pick("ပုံ ရှင်း", "Clear drawing");
      case "repeat":
        return pick("ထပ်ခါ လုပ်", "Repeat");
      case "forever":
        return pick("အမြဲ လုပ်", "Forever");
      case "if_touch_edge":
        return pick("အစွန်းထိရင်", "If touching edge");
      case "if_x_gt":
        return pick("x ကြီးရင်", "If x greater than");
      case "set_var":
        return pick("ကိန်းရှင် သတ်မှတ်", "Set variable");
      case "change_var":
        return pick("ကိန်းရှင် ပြောင်း", "Change variable");
      default:
        return type;
    }
  }

  /// Human label for a challenge check, from its type + params.
  String checkLabel(ChallengeCheck check) {
    final p = check.params;
    String numOf(String key) {
      final raw = p[key];
      if (raw is num) {
        return raw == raw.roundToDouble()
            ? raw.round().toString()
            : raw.toString();
      }
      return raw?.toString() ?? "";
    }

    switch (check.type) {
      case "min_blocks":
        return pick(
          "\"${blockLabel(check.paramText("block"))}\" ဘလောက် ${numOf("count")} ခု အနည်းဆုံး သုံးပါ",
          "Use at least ${numOf("count")} \"${blockLabel(check.paramText("block"))}\" blocks",
        );
      case "max_blocks":
        return pick(
          "ဘလောက် ${numOf("count")} ခုထက် မပိုပါနှင့်",
          "Use at most ${numOf("count")} blocks",
        );
      case "sprite_moved":
        return pick(
          "ဇာတ်ကောင် ${numOf("minDist")} အကွာအဝေး ရွေ့ပါ",
          "Move the sprite at least ${numOf("minDist")} steps",
        );
      case "sprite_x_gt":
        return pick(
          "x က ${numOf("value")} ထက် ကြီးရမည်",
          "Finish with x greater than ${numOf("value")}",
        );
      case "sprite_x_lt":
        return pick(
          "x က ${numOf("value")} ထက် ငယ်ရမည်",
          "Finish with x less than ${numOf("value")}",
        );
      case "sprite_y_gt":
        return pick(
          "y က ${numOf("value")} ထက် ကြီးရမည်",
          "Finish with y greater than ${numOf("value")}",
        );
      case "sprite_y_lt":
        return pick(
          "y က ${numOf("value")} ထက် ငယ်ရမည်",
          "Finish with y less than ${numOf("value")}",
        );
      case "drew":
        return pick(
          "မျဉ်း ${numOf("minSegments")} ကြောင်း အနည်းဆုံး ဆွဲပါ",
          "Draw at least ${numOf("minSegments")} lines",
        );
      case "said":
        return pick(
          "\"${check.paramText("contains")}\" ပါတဲ့ စကား ပြောပါ",
          "Say something containing \"${check.paramText("contains")}\"",
        );
      case "used_loop":
        return pick("ထပ်ခါဘလောက် သုံးပါ", "Use a loop block");
      case "var_equals":
        return pick(
          "${check.paramText("name", "score")} = ${numOf("value")} ဖြစ်ရမည်",
          "${check.paramText("name", "score")} must equal ${numOf("value")}",
        );
      case "reached":
        return pick(
          "(${numOf("x")}, ${numOf("y")}) အနီးသို့ ရောက်ပါ",
          "Reach near (${numOf("x")}, ${numOf("y")})",
        );
      case "pen_color_used":
        return pick(
          "ခဲတံအရောင် ${check.paramText("color")} သုံးပါ",
          "Use pen color ${check.paramText("color")}",
        );
      default:
        return check.type;
    }
  }
}

/// Palette grouping: category -> block types, in display order.
const Map<String, List<String>> kPalette = {
  "move": [
    "move",
    "turn_right",
    "turn_left",
    "goto_xy",
    "set_x",
    "set_y",
    "glide",
    "bounce_if_edge",
  ],
  "looks": ["say", "wait", "show", "hide", "set_size", "next_costume", "beep"],
  "pen": ["pen_down", "pen_up", "pen_color", "pen_size", "clear"],
  "control": ["repeat", "forever", "if_touch_edge", "if_x_gt"],
  "variable": ["set_var", "change_var"],
};
