"""Generates CalculatorApp.xcodeproj/project.pbxproj and the shared scheme."""
from pathlib import Path
import hashlib

ROOT = Path(__file__).resolve().parent.parent / "CalculatorApp"
XCODEPROJ = ROOT / "CalculatorApp.xcodeproj"


def uid(key: str) -> str:
    return hashlib.sha1(f"calculator-app::{key}".encode()).hexdigest()[:24].upper()


APP_SOURCES = [
    ("CalculatorApp.swift", ""),
    ("ContentView.swift", ""),
    ("CalculatorTypes.swift", "Engine"),
    ("MathFunctions.swift", "Engine"),
    ("ScientificEvaluator.swift", "Engine"),
    ("CalculatorFormatter.swift", "Engine"),
    ("CalculatorEngine.swift", "Engine"),
    ("HistoryManager.swift", "Managers"),
    ("Haptics.swift", "Managers"),
    ("CalculatorTheme.swift", "Views"),
    ("CalculatorButton.swift", "Views"),
    ("DisplayView.swift", "Views"),
    ("StandardKeypad.swift", "Views"),
    ("ScientificKeypad.swift", "Views"),
    ("CalculatorView.swift", "Views"),
    ("HistoryView.swift", "Views"),
]

TEST_SOURCES = [
    "CalculatorEngineTests.swift",
    "ScientificEvaluatorTests.swift",
    "FormatterTests.swift",
    "HistoryManagerTests.swift",
]

lines = []
def add(text=""):
    lines.append(text)


add("// !$*UTF8*$!")
add("{")
add("\tarchiveVersion = 1;")
add("\tclasses = {")
add("\t};")
add("\tobjectVersion = 56;")
add("\tobjects = {")

# ---------- PBXBuildFile ----------
add("/* Begin PBXBuildFile section */")
for filename, folder in APP_SOURCES:
    key = f"build::{folder}/{filename}"
    ref_key = f"ref::{folder}/{filename}" if folder else f"ref::{filename}"
    add(f"\t\t{uid(key)} /* {filename} in Sources */ = {{isa = PBXBuildFile; fileRef = {uid(ref_key)} /* {filename} */; }};")
assets_build = uid("build::Assets.xcassets")
add(f"\t\t{assets_build} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {uid('ref::Assets.xcassets')} /* Assets.xcassets */; }};")
for filename in TEST_SOURCES:
    key = f"build::tests/{filename}"
    add(f"\t\t{uid(key)} /* {filename} in Sources */ = {{isa = PBXBuildFile; fileRef = {uid('ref::tests/' + filename)} /* {filename} */; }};")
add("/* End PBXBuildFile section */")

# ---------- PBXFileReference ----------
add("/* Begin PBXFileReference section */")
app_product = uid("ref::product::app")
test_product = uid("ref::product::tests")
add(f"\t\t{app_product} /* CalculatorApp.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = CalculatorApp.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
add(f"\t\t{test_product} /* CalculatorAppTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = CalculatorAppTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
for filename, folder in APP_SOURCES:
    key = f"ref::{folder}/{filename}" if folder else f"ref::{filename}"
    add(f"\t\t{uid(key)} /* {filename} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {filename}; sourceTree = \"<group>\"; }};")
add(f"\t\t{uid('ref::Assets.xcassets')} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
add(f"\t\t{uid('ref::Info.plist')} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
for filename in TEST_SOURCES:
    key = f"ref::tests/{filename}"
    add(f"\t\t{uid(key)} /* {filename} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {filename}; sourceTree = \"<group>\"; }};")
add("/* End PBXFileReference section */")

# ---------- PBXFrameworksBuildPhase ----------
add("/* Begin PBXFrameworksBuildPhase section */")
add(f"\t\t{uid('phase::frameworks::app')} /* Frameworks */ = {{")
add("\t\t\tisa = PBXFrameworksBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add(f"\t\t{uid('phase::frameworks::tests')} /* Frameworks */ = {{")
add("\t\t\tisa = PBXFrameworksBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("/* End PBXFrameworksBuildPhase section */")

# ---------- PBXGroup ----------
add("/* Begin PBXGroup section */")
main_group = uid("group::main")
products_group = uid("group::products")
app_group = uid("group::app")
engine_group = uid("group::engine")
managers_group = uid("group::managers")
views_group = uid("group::views")
tests_group = uid("group::tests")

add(f"\t\t{main_group} = {{")
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
add(f"\t\t\t\t{app_group} /* CalculatorApp */,")
add(f"\t\t\t\t{tests_group} /* CalculatorAppTests */,")
add(f"\t\t\t\t{products_group} /* Products */,")
add("\t\t\t);")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")

add(f"\t\t{products_group} /* Products */ = {{")
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
add(f"\t\t\t\t{app_product} /* CalculatorApp.app */,")
add(f"\t\t\t\t{test_product} /* CalculatorAppTests.xctest */,")
add("\t\t\t);")
add("\t\t\tname = Products;")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")

add(f"\t\t{app_group} /* CalculatorApp */ = {{")
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
for filename, folder in APP_SOURCES:
    if not folder:
        add(f"\t\t\t\t{uid('ref::' + filename)} /* {filename} */,")
add(f"\t\t\t\t{engine_group} /* Engine */,")
add(f"\t\t\t\t{managers_group} /* Managers */,")
add(f"\t\t\t\t{views_group} /* Views */,")
add(f"\t\t\t\t{uid('ref::Assets.xcassets')} /* Assets.xcassets */,")
add(f"\t\t\t\t{uid('ref::Info.plist')} /* Info.plist */,")
add("\t\t\t);")
add("\t\t\tpath = CalculatorApp;")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")

for group_id, group_name, folder_name in (
    (engine_group, "Engine", "Engine"),
    (managers_group, "Managers", "Managers"),
    (views_group, "Views", "Views"),
):
    add(f"\t\t{group_id} /* {group_name} */ = {{")
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for filename, folder in APP_SOURCES:
        if folder == folder_name:
            add(f"\t\t\t\t{uid('ref::' + folder + '/' + filename)} /* {filename} */,")
    add("\t\t\t);")
    add(f"\t\t\tpath = {folder_name};")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

add(f"\t\t{tests_group} /* CalculatorAppTests */ = {{")
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
for filename in TEST_SOURCES:
    add(f"\t\t\t\t{uid('ref::tests/' + filename)} /* {filename} */,")
add("\t\t\t);")
add("\t\t\tpath = CalculatorAppTests;")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")
add("/* End PBXGroup section */")

# ---------- PBXNativeTarget ----------
app_target = uid("target::app")
test_target = uid("target::tests")
add("/* Begin PBXNativeTarget section */")
add(f"\t\t{app_target} /* CalculatorApp */ = {{")
add("\t\t\tisa = PBXNativeTarget;")
add(f"\t\t\tbuildConfigurationList = {uid('configlist::app')} /* Build configuration list for PBXNativeTarget \"CalculatorApp\" */;")
add("\t\t\tbuildPhases = (")
add(f"\t\t\t\t{uid('phase::sources::app')} /* Sources */,")
add(f"\t\t\t\t{uid('phase::frameworks::app')} /* Frameworks */,")
add(f"\t\t\t\t{uid('phase::resources::app')} /* Resources */,")
add("\t\t\t);")
add("\t\t\tbuildRules = (")
add("\t\t\t);")
add("\t\t\tdependencies = (")
add("\t\t\t);")
add("\t\t\tname = CalculatorApp;")
add("\t\t\tproductName = CalculatorApp;")
add(f"\t\t\tproductReference = {app_product} /* CalculatorApp.app */;")
add("\t\t\tproductType = \"com.apple.product-type.application\";")
add("\t\t};")
add(f"\t\t{test_target} /* CalculatorAppTests */ = {{")
add("\t\t\tisa = PBXNativeTarget;")
add(f"\t\t\tbuildConfigurationList = {uid('configlist::tests')} /* Build configuration list for PBXNativeTarget \"CalculatorAppTests\" */;")
add("\t\t\tbuildPhases = (")
add(f"\t\t\t\t{uid('phase::sources::tests')} /* Sources */,")
add(f"\t\t\t\t{uid('phase::frameworks::tests')} /* Frameworks */,")
add("\t\t\t);")
add("\t\t\tbuildRules = (")
add("\t\t\t);")
add("\t\t\tdependencies = (")
add(f"\t\t\t\t{uid('dependency::tests')} /* PBXTargetDependency */,")
add("\t\t\t);")
add("\t\t\tname = CalculatorAppTests;")
add("\t\t\tproductName = CalculatorAppTests;")
add(f"\t\t\tproductReference = {test_product} /* CalculatorAppTests.xctest */;")
add("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
add("\t\t};")
add("/* End PBXNativeTarget section */")

# ---------- PBXProject ----------
project_id = uid("project")
add("/* Begin PBXProject section */")
add(f"\t\t{project_id} /* Project object */ = {{")
add("\t\t\tisa = PBXProject;")
add("\t\t\tattributes = {")
add("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
add("\t\t\t\tLastSwiftUpdateCheck = 1530;")
add("\t\t\t\tLastUpgradeCheck = 1530;")
add("\t\t\t\tTargetAttributes = {")
add(f"\t\t\t\t\t{app_target} = {{")
add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.3;")
add("\t\t\t\t\t};")
add(f"\t\t\t\t\t{test_target} = {{")
add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.3;")
add("\t\t\t\t\t\tTestTargetID = " + app_target + ";")
add("\t\t\t\t\t};")
add("\t\t\t\t};")
add("\t\t\t};")
add("\t\t\tbuildConfigurationList = " + uid("configlist::project") + ' /* Build configuration list for PBXProject "CalculatorApp" */;')
add('\t\t\tcompatibilityVersion = "Xcode 14.0";')
add("\t\t\tdevelopmentRegion = en;")
add("\t\t\thasScannedForEncodings = 0;")
add("\t\t\tknownRegions = (")
add("\t\t\t\ten,")
add("\t\t\t\tBase,")
add("\t\t\t);")
add(f"\t\t\tmainGroup = {main_group};")
add("\t\t\tproductRefGroup = " + products_group + " /* Products */;")
add('\t\t\tprojectDirPath = "";')
add("\t\t\tprojectRoot = \"\";")
add("\t\t\ttargets = (")
add(f"\t\t\t\t{app_target} /* CalculatorApp */,")
add(f"\t\t\t\t{test_target} /* CalculatorAppTests */,")
add("\t\t\t);")
add("\t\t};")
add("/* End PBXProject section */")

# ---------- PBXResourcesBuildPhase ----------
add("/* Begin PBXResourcesBuildPhase section */")
add(f"\t\t{uid('phase::resources::app')} /* Resources */ = {{")
add("\t\t\tisa = PBXResourcesBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
add(f"\t\t\t\t{assets_build} /* Assets.xcassets in Resources */,")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("/* End PBXResourcesBuildPhase section */")

# ---------- PBXSourcesBuildPhase ----------
add("/* Begin PBXSourcesBuildPhase section */")
add(f"\t\t{uid('phase::sources::app')} /* Sources */ = {{")
add("\t\t\tisa = PBXSourcesBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
for filename, folder in APP_SOURCES:
    key = f"build::{folder}/{filename}"
    add(f"\t\t\t\t{uid(key)} /* {filename} in Sources */,")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add(f"\t\t{uid('phase::sources::tests')} /* Sources */ = {{")
add("\t\t\tisa = PBXSourcesBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
for filename in TEST_SOURCES:
    key = f"build::tests/{filename}"
    add(f"\t\t\t\t{uid(key)} /* {filename} in Sources */,")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("/* End PBXSourcesBuildPhase section */")

# ---------- PBXTargetDependency ----------
add("/* Begin PBXTargetDependency section */")
add(f"\t\t{uid('dependency::tests')} /* PBXTargetDependency */ = {{")
add("\t\t\tisa = PBXTargetDependency;")
add(f"\t\t\ttarget = {app_target} /* CalculatorApp */;")
add(f"\t\t\ttargetProxy = {uid('proxy::app')} /* PBXContainerItemProxy */;")
add("\t\t};")
add("/* End PBXTargetDependency section */")

# ---------- PBXContainerItemProxy ----------
add("/* Begin PBXContainerItemProxy section */")
add(f"\t\t{uid('proxy::app')} /* PBXContainerItemProxy */ = {{")
add("\t\t\tisa = PBXContainerItemProxy;")
add("\t\t\tcontainerPortal = " + project_id + ' /* Project object */;')
add("\t\t\tproxyType = 1;")
add(f"\t\t\tremoteGlobalIDString = {app_target};")
add("\t\t\tremoteInfo = CalculatorApp;")
add("\t\t};")
add("/* End PBXContainerItemProxy section */")

# ---------- XCBuildConfiguration ----------
def config(id_key, display_name, settings):
    cid = uid(f"config::{id_key}")
    add(f"\t\t{cid} /* {display_name} */ = {{")
    add("\t\t\tisa = XCBuildConfiguration;")
    add("\t\t\tbuildSettings = {")
    for key, value in settings.items():
        if isinstance(value, list):
            add(f"\t\t\t\t{key} = (")
            for item in value:
                add(f'\t\t\t\t\t"{item}",')
            add("\t\t\t\t);")
        elif isinstance(value, bool):
            add(f"\t\t\t\t{key} = {'YES' if value else 'NO'};")
        elif isinstance(value, str) and (" " in value or "$" in value or "/" in value):
            add(f'\t\t\t\t{key} = "{value}";')
        else:
            add(f"\t\t\t\t{key} = {value};")
    add("\t\t\t};")
    add(f"\t\t\tname = {display_name};")
    add("\t\t};")
    return cid


add("/* Begin XCBuildConfiguration section */")
project_common = {
    "ALWAYS_SEARCH_USER_PATHS": False,
    "CLANG_ENABLE_MODULES": True,
    "CLANG_ENABLE_OBJC_ARC": True,
    "CLANG_WARN_DOCUMENTATION_COMMENTS": True,
    "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER": True,
    "CLANG_WARN_UNGUARDED_AVAILABILITY": "YES_AGGRESSIVE",
    "COPY_PHASE_STRIP": False,
    "ENABLE_STRICT_OBJC_MSGSEND": True,
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "GCC_NO_COMMON_BLOCKS": True,
    "GCC_WARN_UNDECLARED_SELECTOR": True,
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
    "SDKROOT": "iphoneos",
    "SWIFT_VERSION": "5.0",
}
config("Debug_Project", "Debug", {
    **project_common,
    "DEBUG_INFORMATION_FORMAT": "dwarf",
    "ENABLE_TESTABILITY": True,
    "GCC_DYNAMIC_NO_PIC": False,
    "GCC_OPTIMIZATION_LEVEL": 0,
    "GCC_PREPROCESSOR_DEFINITIONS": ["DEBUG=1", "$(inherited)"],
    "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
    "MTL_FAST_MATH": True,
    "ONLY_ACTIVE_ARCH": True,
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
    "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
})
config("Release_Project", "Release", {
    **project_common,
    "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
    "ENABLE_NS_ASSERTIONS": False,
    "MTL_ENABLE_DEBUG_INFO": False,
    "MTL_FAST_MATH": True,
    "SWIFT_COMPILATION_MODE": "wholemodule",
    "SWIFT_OPTIMIZATION_LEVEL": "-O",
})

app_common = {
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "CODE_SIGN_STYLE": "Manual",
    "CURRENT_PROJECT_VERSION": 1,
    "DEVELOPMENT_TEAM": "",
    "ENABLE_PREVIEWS": True,
    "GENERATE_INFOPLIST_FILE": False,
    "INFOPLIST_FILE": "CalculatorApp/Info.plist",
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
    "MARKETING_VERSION": "1.0",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.ipadoscalculator.app",
    "PRODUCT_NAME": "CalculatorApp",
    "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
    "SWIFT_EMIT_LOC_STRINGS": True,
    "TARGETED_DEVICE_FAMILY": "1,2",
}
config("Debug_App", "Debug", {**app_common, "SWIFT_OPTIMIZATION_LEVEL": "-Onone"})
config("Release_App", "Release", {**app_common, "SWIFT_COMPILATION_MODE": "wholemodule", "SWIFT_OPTIMIZATION_LEVEL": "-O"})

tests_common = {
    "BUNDLE_LOADER": "$(TEST_HOST)",
    "CODE_SIGN_STYLE": "Manual",
    "CURRENT_PROJECT_VERSION": 1,
    "DEVELOPMENT_TEAM": "",
    "GENERATE_INFOPLIST_FILE": True,
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks"],
    "MARKETING_VERSION": "1.0",
    "PRODUCT_BUNDLE_IDENTIFIER": "com.ipadoscalculator.appTests",
    "PRODUCT_NAME": "CalculatorAppTests",
    "SWIFT_EMIT_LOC_STRINGS": True,
    "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
    "TARGETED_DEVICE_FAMILY": "1,2",
    "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/CalculatorApp.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/CalculatorApp",
}
config("Debug_Tests", "Debug", tests_common)
config("Release_Tests", "Release", {**tests_common, "SWIFT_COMPILATION_MODE": "wholemodule", "SWIFT_OPTIMIZATION_LEVEL": "-O"})
add("/* End XCBuildConfiguration section */")

# ---------- XCConfigurationList ----------
add("/* Begin XCConfigurationList section */")
config_list = {}
for name, owner_comment in (
    ("project", 'Build configuration list for PBXProject "CalculatorApp"'),
    ("app", 'Build configuration list for PBXNativeTarget "CalculatorApp"'),
    ("tests", 'Build configuration list for PBXNativeTarget "CalculatorAppTests"'),
):
    cid = uid(f"configlist::{name}")
    config_list[name] = cid
    debug_name = "Debug_Project" if name == "project" else ("Debug_App" if name == "app" else "Debug_Tests")
    release_name = "Release_Project" if name == "project" else ("Release_App" if name == "app" else "Release_Tests")
    add(f"\t\t{cid} /* {owner_comment} */ = {{")
    add("\t\t\tisa = XCConfigurationList;")
    add("\t\t\tbuildConfigurations = (")
    add(f"\t\t\t\t{uid('config::' + debug_name)} /* {debug_name} */,")
    add(f"\t\t\t\t{uid('config::' + release_name)} /* {release_name} */,")
    add("\t\t\t);")
    add("\t\t\tdefaultConfigurationIsVisible = 0;")
    add(f"\t\t\tdefaultConfigurationName = {'Release' if name == 'project' else 'Debug'};")
    add("\t\t};")
add("/* End XCConfigurationList section */")

add("\t};")
add(f"\trootObject = {project_id} /* Project object */;")
add("}")

pbxproj = "\n".join(lines) + "\n"
(XCODEPROJ / "project.pbxproj").write_text(pbxproj, encoding="utf-8")

workspace = """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
"""
(XCODEPROJ / "project.xcworkspace" / "contents.xcworkspacedata").write_text(workspace, encoding="utf-8")

scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1530"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target}"
               BuildableName = "CalculatorApp.app"
               BlueprintName = "CalculatorApp"
               ReferencedContainer = "container:CalculatorApp.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "NO"
            buildForProfiling = "NO"
            buildForArchiving = "NO"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target}"
               BuildableName = "CalculatorAppTests.xctest"
               BlueprintName = "CalculatorAppTests"
               ReferencedContainer = "container:CalculatorApp.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target}"
               BuildableName = "CalculatorAppTests.xctest"
               BlueprintName = "CalculatorAppTests"
               ReferencedContainer = "container:CalculatorApp.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target}"
            BuildableName = "CalculatorApp.app"
            BlueprintName = "CalculatorApp"
            ReferencedContainer = "container:CalculatorApp.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target}"
            BuildableName = "CalculatorApp.app"
            BlueprintName = "CalculatorApp"
            ReferencedContainer = "container:CalculatorApp.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
(XCODEPROJ / "project.xcworkspace" / "xcshareddata" / "xcschemes" / "CalculatorApp.xcscheme").write_text(scheme, encoding="utf-8")
print("Generated project.pbxproj and shared scheme")
