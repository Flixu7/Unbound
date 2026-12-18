#!/usr/bin/env python3
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PBX_DIR = ROOT / "Unbound.xcodeproj"
SCHEMES_DIR = PBX_DIR / "xcshareddata" / "xcschemes"


def uid(name: str) -> str:
    return hashlib.md5(name.encode("utf-8")).hexdigest()[:24].upper()


def generate():
    PBX_DIR.mkdir(parents=True, exist_ok=True)
    SCHEMES_DIR.mkdir(parents=True, exist_ok=True)

    core_sources = sorted([p.name for p in (ROOT / "Packages" / "UnboundCore" / "Sources" / "UnboundCore").glob("*.swift")])
    app_sources = sorted([p for p in (ROOT / "Unbound" / "Sources").rglob("*.swift")], key=lambda p: p.as_posix())
    widget_sources = sorted([p.name for p in (ROOT / "UnboundWidget" / "Sources").glob("*.swift")])

    proj_id = uid("PBXProject")
    main_group_id = uid("MainGroup")
    products_group_id = uid("ProductsGroup")
    frameworks_group_id = uid("FrameworksGroup")

    # Targets
    core_target_id = uid("Target_UnboundCore")
    app_target_id = uid("Target_Unbound")
    widget_target_id = uid("Target_UnboundWidget")
    blocker_target_id = uid("Target_UnboundContentBlocker")
    tests_target_id = uid("Target_UnboundTests")

    # Product FileRefs
    core_prod_id = uid("Product_UnboundCore.framework")
    app_prod_id = uid("Product_Unbound.app")
    widget_prod_id = uid("Product_UnboundWidget.appex")
    blocker_prod_id = uid("Product_UnboundContentBlocker.appex")
    tests_prod_id = uid("Product_UnboundTests.xctest")

    # Link UnboundCore.framework into targets + embed into App
    core_bf_app = uid("BF_Core_App")
    core_bf_widget = uid("BF_Core_Widget")
    core_bf_blocker = uid("BF_Core_Blocker")
    core_bf_tests = uid("BF_Core_Tests")
    embed_core_bf = uid("BF_Embed_Core")

    # System frameworks for Widget
    fw_widgetkit_ref = uid("FW_WidgetKit")
    fw_swiftui_ref = uid("FW_SwiftUI")
    fw_widgetkit_bf = uid("BF_WidgetKit")
    fw_swiftui_bf = uid("BF_SwiftUI")

    file_refs = []
    build_files = []

    # Core sources
    core_src_bfs = []
    core_src_refs = []
    for name in core_sources:
        fref = uid(f"File_Core_{name}")
        bf = uid(f"BF_Core_{name}")
        file_refs.append((fref, name, f"Packages/UnboundCore/Sources/UnboundCore/{name}", "sourcecode.swift"))
        build_files.append((bf, fref, name))
        core_src_refs.append((fref, name))
        core_src_bfs.append((bf, name))

    # App sources
    app_src_bfs = []
    app_src_refs = []
    for src_path in app_sources:
        name = src_path.name
        rel = src_path.relative_to(ROOT).as_posix()
        fref = uid(f"File_App_{rel}")
        bf = uid(f"BF_App_{rel}")
        file_refs.append((fref, name, rel, "sourcecode.swift"))
        build_files.append((bf, fref, name))
        app_src_refs.append((fref, name))
        app_src_bfs.append((bf, name))

    # Assets
    assets_ref = uid("File_App_Assets")
    assets_bf = uid("BF_App_Assets")
    file_refs.append((assets_ref, "Assets.xcassets", "Unbound/Assets.xcassets", "folder.assetcatalog"))
    build_files.append((assets_bf, assets_ref, "Assets.xcassets"))

    app_info_ref = uid("File_App_Info")
    app_ent_ref = uid("File_App_Ent")
    file_refs.append((app_info_ref, "Info.plist", "Unbound/Info.plist", "text.plist.xml"))
    file_refs.append((app_ent_ref, "Unbound.entitlements", "Unbound/Unbound.entitlements", "text.plist.entitlements"))

    # Widget sources
    widget_src_bfs = []
    widget_src_refs = []
    for name in widget_sources:
        fref = uid(f"File_Widget_{name}")
        bf = uid(f"BF_Widget_{name}")
        file_refs.append((fref, name, f"UnboundWidget/Sources/{name}", "sourcecode.swift"))
        build_files.append((bf, fref, name))
        widget_src_refs.append((fref, name))
        widget_src_bfs.append((bf, name))

    widget_info_ref = uid("File_Widget_Info")
    widget_ent_ref = uid("File_Widget_Ent")
    file_refs.append((widget_info_ref, "Info.plist", "UnboundWidget/Info.plist", "text.plist.xml"))
    file_refs.append((widget_ent_ref, "UnboundWidget.entitlements", "UnboundWidget/UnboundWidget.entitlements", "text.plist.entitlements"))

    # Blocker files
    blocker_src_ref = uid("File_Blocker_Handler")
    blocker_src_bf = uid("BF_Blocker_Handler")
    file_refs.append((blocker_src_ref, "ContentBlockerRequestHandler.swift", "UnboundContentBlocker/ContentBlockerRequestHandler.swift", "sourcecode.swift"))
    build_files.append((blocker_src_bf, blocker_src_ref, "ContentBlockerRequestHandler.swift"))

    blocker_json_ref = uid("File_Blocker_JSON")
    blocker_json_bf = uid("BF_Blocker_JSON")
    file_refs.append((blocker_json_ref, "blockerList.json", "UnboundContentBlocker/blockerList.json", "text.json"))
    build_files.append((blocker_json_bf, blocker_json_ref, "blockerList.json"))

    blocker_info_ref = uid("File_Blocker_Info")
    blocker_ent_ref = uid("File_Blocker_Ent")
    file_refs.append((blocker_info_ref, "Info.plist", "UnboundContentBlocker/Info.plist", "text.plist.xml"))
    file_refs.append((blocker_ent_ref, "UnboundContentBlocker.entitlements", "UnboundContentBlocker/UnboundContentBlocker.entitlements", "text.plist.entitlements"))

    # Tests
    tests_src_ref = uid("File_Tests_Swift")
    tests_src_bf = uid("BF_Tests_Swift")
    file_refs.append((tests_src_ref, "UnboundTests.swift", "UnboundTests/UnboundTests.swift", "sourcecode.swift"))
    build_files.append((tests_src_bf, tests_src_ref, "UnboundTests.swift"))

    # Embed extensions build files
    embed_widget_bf = uid("BF_Embed_Widget")
    embed_blocker_bf = uid("BF_Embed_Blocker")

    # Groups
    core_group_id = uid("Group_UnboundCore")
    app_group_id = uid("Group_Unbound")
    widget_group_id = uid("Group_UnboundWidget")
    blocker_group_id = uid("Group_UnboundContentBlocker")
    tests_group_id = uid("Group_UnboundTests")

    # Build Phases
    core_sources_phase = uid("Phase_Core_Sources")
    core_frameworks_phase = uid("Phase_Core_Frameworks")

    app_sources_phase = uid("Phase_App_Sources")
    app_frameworks_phase = uid("Phase_App_Frameworks")
    app_resources_phase = uid("Phase_App_Resources")
    app_embed_frameworks_phase = uid("Phase_App_EmbedFrameworks")
    app_embed_phase = uid("Phase_App_EmbedExtensions")

    widget_sources_phase = uid("Phase_Widget_Sources")
    widget_frameworks_phase = uid("Phase_Widget_Frameworks")
    widget_resources_phase = uid("Phase_Widget_Resources")

    blocker_sources_phase = uid("Phase_Blocker_Sources")
    blocker_frameworks_phase = uid("Phase_Blocker_Frameworks")
    blocker_resources_phase = uid("Phase_Blocker_Resources")

    tests_sources_phase = uid("Phase_Tests_Sources")
    tests_frameworks_phase = uid("Phase_Tests_Frameworks")
    tests_resources_phase = uid("Phase_Tests_Resources")

    # Dependencies & Proxies
    proxy_core_for_app = uid("Proxy_CoreForApp")
    dep_core_for_app = uid("Dep_CoreForApp")
    proxy_core_for_widget = uid("Proxy_CoreForWidget")
    dep_core_for_widget = uid("Dep_CoreForWidget")
    proxy_core_for_blocker = uid("Proxy_CoreForBlocker")
    dep_core_for_blocker = uid("Dep_CoreForBlocker")
    proxy_core_for_tests = uid("Proxy_CoreForTests")
    dep_core_for_tests = uid("Dep_CoreForTests")

    proxy_widget = uid("Proxy_Widget")
    dep_widget = uid("Dep_Widget")
    proxy_blocker = uid("Proxy_Blocker")
    dep_blocker = uid("Dep_Blocker")
    proxy_app_for_tests = uid("Proxy_AppForTests")
    dep_app_for_tests = uid("Dep_AppForTests")

    # Configuration Lists & Build Configurations
    proj_cfg_list = uid("CfgList_Proj")
    proj_dbg = uid("Cfg_Proj_Debug")
    proj_rel = uid("Cfg_Proj_Release")

    core_cfg_list = uid("CfgList_Core")
    core_dbg = uid("Cfg_Core_Debug")
    core_rel = uid("Cfg_Core_Release")

    app_cfg_list = uid("CfgList_App")
    app_dbg = uid("Cfg_App_Debug")
    app_rel = uid("Cfg_App_Release")

    widget_cfg_list = uid("CfgList_Widget")
    widget_dbg = uid("Cfg_Widget_Debug")
    widget_rel = uid("Cfg_Widget_Release")

    blocker_cfg_list = uid("CfgList_Blocker")
    blocker_dbg = uid("Cfg_Blocker_Debug")
    blocker_rel = uid("Cfg_Blocker_Release")

    tests_cfg_list = uid("CfgList_Tests")
    tests_dbg = uid("Cfg_Tests_Debug")
    tests_rel = uid("Cfg_Tests_Release")

    lines = []
    w = lines.append

    w("// !$*UTF8*$!")
    w("{")
    w("\tarchiveVersion = 1;")
    w("\tclasses = {")
    w("\t};")
    w("\tobjectVersion = 56;")
    w("\tobjects = {")

    # PBXBuildFile
    w("/* Begin PBXBuildFile section */")
    for bf, fref, name in build_files:
        w(f"\t\t{bf} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fref} /* {name} */; }};")
    w(f"\t\t{core_bf_app} /* UnboundCore.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {core_prod_id} /* UnboundCore.framework */; }};")
    w(f"\t\t{core_bf_widget} /* UnboundCore.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {core_prod_id} /* UnboundCore.framework */; }};")
    w(f"\t\t{core_bf_blocker} /* UnboundCore.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {core_prod_id} /* UnboundCore.framework */; }};")
    w(f"\t\t{core_bf_tests} /* UnboundCore.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {core_prod_id} /* UnboundCore.framework */; }};")
    w(f"\t\t{embed_core_bf} /* UnboundCore.framework in Embed Frameworks */ = {{isa = PBXBuildFile; fileRef = {core_prod_id} /* UnboundCore.framework */; settings = {{ATTRIBUTES = (CodeSignOnCopy, RemoveHeadersOnCopy, ); }}; }};")
    w(f"\t\t{fw_widgetkit_bf} /* WidgetKit.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {fw_widgetkit_ref} /* WidgetKit.framework */; }};")
    w(f"\t\t{fw_swiftui_bf} /* SwiftUI.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {fw_swiftui_ref} /* SwiftUI.framework */; }};")
    w(f"\t\t{embed_widget_bf} /* UnboundWidget.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {widget_prod_id} /* UnboundWidget.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")
    w(f"\t\t{embed_blocker_bf} /* UnboundContentBlocker.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {blocker_prod_id} /* UnboundContentBlocker.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")
    w("/* End PBXBuildFile section */")

    # PBXContainerItemProxy
    w("/* Begin PBXContainerItemProxy section */")
    for p_id, t_id, t_name in [
        (proxy_core_for_app, core_target_id, "UnboundCore"),
        (proxy_core_for_widget, core_target_id, "UnboundCore"),
        (proxy_core_for_blocker, core_target_id, "UnboundCore"),
        (proxy_core_for_tests, core_target_id, "UnboundCore"),
        (proxy_widget, widget_target_id, "UnboundWidget"),
        (proxy_blocker, blocker_target_id, "UnboundContentBlocker"),
        (proxy_app_for_tests, app_target_id, "Unbound"),
    ]:
        w(f"\t\t{p_id} /* PBXContainerItemProxy */ = {{")
        w("\t\t\tisa = PBXContainerItemProxy;")
        w(f"\t\t\tcontainerPortal = {proj_id} /* Project object */;")
        w("\t\t\tproxyType = 1;")
        w(f"\t\t\tremoteGlobalIDString = {t_id};")
        w(f"\t\t\tremoteInfo = {t_name};")
        w("\t\t};")
    w("/* End PBXContainerItemProxy section */")

    # PBXCopyFilesBuildPhase
    w("/* Begin PBXCopyFilesBuildPhase section */")
    w(f"\t\t{app_embed_frameworks_phase} /* Embed Frameworks */ = {{")
    w("\t\t\tisa = PBXCopyFilesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tdstPath = \"\";")
    w("\t\t\tdstSubfolderSpec = 10;")
    w(f"\t\t\tfiles = ({embed_core_bf} /* UnboundCore.framework in Embed Frameworks */, );")
    w("\t\t\tname = \"Embed Frameworks\";")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")

    w(f"\t\t{app_embed_phase} /* Embed Foundation Extensions */ = {{")
    w("\t\t\tisa = PBXCopyFilesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tdstPath = \"\";")
    w("\t\t\tdstSubfolderSpec = 13;")
    w("\t\t\tfiles = (")
    w(f"\t\t\t\t{embed_widget_bf} /* UnboundWidget.appex in Embed Foundation Extensions */,")
    w(f"\t\t\t\t{embed_blocker_bf} /* UnboundContentBlocker.appex in Embed Foundation Extensions */,")
    w("\t\t\t);")
    w("\t\t\tname = \"Embed Foundation Extensions\";")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXCopyFilesBuildPhase section */")

    # PBXFileReference
    w("/* Begin PBXFileReference section */")
    w(f"\t\t{core_prod_id} /* UnboundCore.framework */ = {{isa = PBXFileReference; explicitFileType = wrapper.framework; includeInIndex = 0; path = UnboundCore.framework; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w(f"\t\t{app_prod_id} /* Unbound.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Unbound.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w(f"\t\t{widget_prod_id} /* UnboundWidget.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = UnboundWidget.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w(f"\t\t{blocker_prod_id} /* UnboundContentBlocker.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = UnboundContentBlocker.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w(f"\t\t{tests_prod_id} /* UnboundTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = UnboundTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w(f"\t\t{fw_widgetkit_ref} /* WidgetKit.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = WidgetKit.framework; path = System/Library/Frameworks/WidgetKit.framework; sourceTree = SDKROOT; }};")
    w(f"\t\t{fw_swiftui_ref} /* SwiftUI.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = SwiftUI.framework; path = System/Library/Frameworks/SwiftUI.framework; sourceTree = SDKROOT; }};")
    for fref, name, path, ftype in file_refs:
        w(f"\t\t{fref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; name = {name}; path = {path}; sourceTree = \"<group>\"; }};")
    w("/* End PBXFileReference section */")

    # PBXFrameworksBuildPhase
    w("/* Begin PBXFrameworksBuildPhase section */")
    w(f"\t\t{core_frameworks_phase} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{app_frameworks_phase} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({core_bf_app} /* UnboundCore.framework in Frameworks */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{widget_frameworks_phase} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({core_bf_widget} /* UnboundCore.framework in Frameworks */, {fw_widgetkit_bf} /* WidgetKit.framework in Frameworks */, {fw_swiftui_bf} /* SwiftUI.framework in Frameworks */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{blocker_frameworks_phase} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({core_bf_blocker} /* UnboundCore.framework in Frameworks */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{tests_frameworks_phase} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({core_bf_tests} /* UnboundCore.framework in Frameworks */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w("/* End PBXFrameworksBuildPhase section */")

    # PBXGroup
    w("/* Begin PBXGroup section */")
    w(f"\t\t{main_group_id} = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    w(f"\t\t\t\t{core_group_id} /* UnboundCore */,")
    w(f"\t\t\t\t{app_group_id} /* Unbound */,")
    w(f"\t\t\t\t{widget_group_id} /* UnboundWidget */,")
    w(f"\t\t\t\t{blocker_group_id} /* UnboundContentBlocker */,")
    w(f"\t\t\t\t{tests_group_id} /* UnboundTests */,")
    w(f"\t\t\t\t{frameworks_group_id} /* Frameworks */,")
    w(f"\t\t\t\t{products_group_id} /* Products */,")
    w("\t\t\t);")
    w("\t\t\tsourceTree = \"<group>\";")
    w("\t\t};")

    w(f"\t\t{core_group_id} /* UnboundCore */ = {{isa = PBXGroup; children = (")
    for fref, name in core_src_refs:
        w(f"\t\t\t{fref} /* {name} */,")
    w("\t\t); name = UnboundCore; sourceTree = \"<group>\"; };")

    w(f"\t\t{app_group_id} /* Unbound */ = {{isa = PBXGroup; children = (")
    for fref, name in app_src_refs:
        w(f"\t\t\t{fref} /* {name} */,")
    w(f"\t\t\t{assets_ref} /* Assets.xcassets */,")
    w(f"\t\t\t{app_info_ref} /* Info.plist */,")
    w(f"\t\t\t{app_ent_ref} /* Unbound.entitlements */,")
    w("\t\t); name = Unbound; sourceTree = \"<group>\"; };")

    w(f"\t\t{widget_group_id} /* UnboundWidget */ = {{isa = PBXGroup; children = (")
    for fref, name in widget_src_refs:
        w(f"\t\t\t{fref} /* {name} */,")
    w(f"\t\t\t{widget_info_ref} /* Info.plist */,")
    w(f"\t\t\t{widget_ent_ref} /* UnboundWidget.entitlements */,")
    w("\t\t); name = UnboundWidget; sourceTree = \"<group>\"; };")

    w(f"\t\t{blocker_group_id} /* UnboundContentBlocker */ = {{isa = PBXGroup; children = (")
    w(f"\t\t\t{blocker_src_ref} /* ContentBlockerRequestHandler.swift */,")
    w(f"\t\t\t{blocker_json_ref} /* blockerList.json */,")
    w(f"\t\t\t{blocker_info_ref} /* Info.plist */,")
    w(f"\t\t\t{blocker_ent_ref} /* UnboundContentBlocker.entitlements */,")
    w("\t\t); name = UnboundContentBlocker; sourceTree = \"<group>\"; };")

    w(f"\t\t{tests_group_id} /* UnboundTests */ = {{isa = PBXGroup; children = ({tests_src_ref} /* UnboundTests.swift */, ); name = UnboundTests; sourceTree = \"<group>\"; }};")
    w(f"\t\t{frameworks_group_id} /* Frameworks */ = {{isa = PBXGroup; children = ({fw_widgetkit_ref} /* WidgetKit.framework */, {fw_swiftui_ref} /* SwiftUI.framework */, ); name = Frameworks; sourceTree = \"<group>\"; }};")
    w(f"\t\t{products_group_id} /* Products */ = {{isa = PBXGroup; children = ({core_prod_id} /* UnboundCore.framework */, {app_prod_id} /* Unbound.app */, {widget_prod_id} /* UnboundWidget.appex */, {blocker_prod_id} /* UnboundContentBlocker.appex */, {tests_prod_id} /* UnboundTests.xctest */, ); name = Products; sourceTree = \"<group>\"; }};")
    w("/* End PBXGroup section */")

    # PBXNativeTarget
    w("/* Begin PBXNativeTarget section */")
    w(f"\t\t{core_target_id} /* UnboundCore */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {core_cfg_list};")
    w(f"\t\t\tbuildPhases = ({core_sources_phase}, {core_frameworks_phase});")
    w("\t\t\tbuildRules = ();")
    w("\t\t\tdependencies = ();")
    w("\t\t\tname = UnboundCore;")
    w("\t\t\tproductName = UnboundCore;")
    w(f"\t\t\tproductReference = {core_prod_id};")
    w("\t\t\tproductType = \"com.apple.product-type.framework\";")
    w("\t\t};")

    w(f"\t\t{app_target_id} /* Unbound */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {app_cfg_list};")
    w(f"\t\t\tbuildPhases = ({app_sources_phase}, {app_frameworks_phase}, {app_resources_phase}, {app_embed_frameworks_phase}, {app_embed_phase});")
    w("\t\t\tbuildRules = ();")
    w(f"\t\t\tdependencies = ({dep_core_for_app}, {dep_widget}, {dep_blocker});")
    w("\t\t\tname = Unbound;")
    w("\t\t\tproductName = Unbound;")
    w(f"\t\t\tproductReference = {app_prod_id};")
    w("\t\t\tproductType = \"com.apple.product-type.application\";")
    w("\t\t};")

    w(f"\t\t{widget_target_id} /* UnboundWidget */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {widget_cfg_list};")
    w(f"\t\t\tbuildPhases = ({widget_sources_phase}, {widget_frameworks_phase}, {widget_resources_phase});")
    w("\t\t\tbuildRules = ();")
    w(f"\t\t\tdependencies = ({dep_core_for_widget}, );")
    w("\t\t\tname = UnboundWidget;")
    w("\t\t\tproductName = UnboundWidget;")
    w(f"\t\t\tproductReference = {widget_prod_id};")
    w("\t\t\tproductType = \"com.apple.product-type.app-extension\";")
    w("\t\t};")

    w(f"\t\t{blocker_target_id} /* UnboundContentBlocker */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {blocker_cfg_list};")
    w(f"\t\t\tbuildPhases = ({blocker_sources_phase}, {blocker_frameworks_phase}, {blocker_resources_phase});")
    w("\t\t\tbuildRules = ();")
    w(f"\t\t\tdependencies = ({dep_core_for_blocker}, );")
    w("\t\t\tname = UnboundContentBlocker;")
    w("\t\t\tproductName = UnboundContentBlocker;")
    w(f"\t\t\tproductReference = {blocker_prod_id};")
    w("\t\t\tproductType = \"com.apple.product-type.app-extension\";")
    w("\t\t};")

    w(f"\t\t{tests_target_id} /* UnboundTests */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {tests_cfg_list};")
    w(f"\t\t\tbuildPhases = ({tests_sources_phase}, {tests_frameworks_phase}, {tests_resources_phase});")
    w("\t\t\tbuildRules = ();")
    w(f"\t\t\tdependencies = ({dep_core_for_tests}, {dep_app_for_tests});")
    w("\t\t\tname = UnboundTests;")
    w("\t\t\tproductName = UnboundTests;")
    w(f"\t\t\tproductReference = {tests_prod_id};")
    w("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
    w("\t\t};")
    w("/* End PBXNativeTarget section */")

    # PBXProject
    w("/* Begin PBXProject section */")
    w(f"\t\t{proj_id} /* Project object */ = {{")
    w("\t\t\tisa = PBXProject;")
    w("\t\t\tattributes = {")
    w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
    w("\t\t\t\tLastSwiftUpdateCheck = 2700;")
    w("\t\t\t\tLastUpgradeCheck = 2700;")
    w(f"\t\t\t\tTargetAttributes = {{ {tests_target_id} = {{ TestTargetID = {app_target_id}; }}; }};")
    w("\t\t\t};")
    w(f"\t\t\tbuildConfigurationList = {proj_cfg_list};")
    w("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
    w("\t\t\tdevelopmentRegion = pl;")
    w("\t\t\thasScannedForEncodings = 0;")
    w("\t\t\tknownRegions = (pl, en, Base);")
    w(f"\t\t\tmainGroup = {main_group_id};")
    w(f"\t\t\tproductRefGroup = {products_group_id} /* Products */;")
    w("\t\t\tprojectDirPath = \"\";")
    w("\t\t\tprojectRoot = \"\";")
    w(f"\t\t\ttargets = ({core_target_id}, {app_target_id}, {widget_target_id}, {blocker_target_id}, {tests_target_id});")
    w("\t\t};")
    w("/* End PBXProject section */")

    # PBXResourcesBuildPhase
    w("/* Begin PBXResourcesBuildPhase section */")
    w(f"\t\t{app_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({assets_bf} /* Assets.xcassets in Resources */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{widget_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{blocker_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({blocker_json_bf} /* blockerList.json in Resources */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{tests_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
    w("/* End PBXResourcesBuildPhase section */")

    # PBXSourcesBuildPhase
    w("/* Begin PBXSourcesBuildPhase section */")
    core_files_str = ", ".join([f"{bf} /* {name} in Sources */" for bf, name in core_src_bfs])
    app_files_str = ", ".join([f"{bf} /* {name} in Sources */" for bf, name in app_src_bfs])
    widget_files_str = ", ".join([f"{bf} /* {name} in Sources */" for bf, name in widget_src_bfs])
    w(f"\t\t{core_sources_phase} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({core_files_str}); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{app_sources_phase} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({app_files_str}); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{widget_sources_phase} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({widget_files_str}); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{blocker_sources_phase} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({blocker_src_bf} /* ContentBlockerRequestHandler.swift in Sources */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w(f"\t\t{tests_sources_phase} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({tests_src_bf} /* UnboundTests.swift in Sources */, ); runOnlyForDeploymentPostprocessing = 0; }};")
    w("/* End PBXSourcesBuildPhase section */")

    # PBXTargetDependency
    w("/* Begin PBXTargetDependency section */")
    for dep_id, t_id, p_id in [
        (dep_core_for_app, core_target_id, proxy_core_for_app),
        (dep_core_for_widget, core_target_id, proxy_core_for_widget),
        (dep_core_for_blocker, core_target_id, proxy_core_for_blocker),
        (dep_core_for_tests, core_target_id, proxy_core_for_tests),
        (dep_widget, widget_target_id, proxy_widget),
        (dep_blocker, blocker_target_id, proxy_blocker),
        (dep_app_for_tests, app_target_id, proxy_app_for_tests),
    ]:
        w(f"\t\t{dep_id} = {{isa = PBXTargetDependency; target = {t_id}; targetProxy = {p_id}; }};")
    w("/* End PBXTargetDependency section */")

    # XCBuildConfiguration
    common_proj_settings = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				SDKROOT = iphoneos;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = "1";
    """

    w("/* Begin XCBuildConfiguration section */")
    w(f"\t\t{proj_dbg} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{common_proj_settings}\n\t\t\t\tENABLE_TESTABILITY = YES;\n\t\t\t\tONLY_ACTIVE_ARCH = YES;\n\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n\t\t\t}}; name = Debug; }};")
    w(f"\t\t{proj_rel} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{common_proj_settings}\n\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n\t\t\t}}; name = Release; }};")

    def target_cfg(cfg_id, name, settings_dict):
        w(f"\t\t{cfg_id} /* {name} */ = {{")
        w("\t\t\tisa = XCBuildConfiguration;")
        w("\t\t\tbuildSettings = {")
        for k, v in settings_dict.items():
            w(f"\t\t\t\t{k} = {v};")
        w("\t\t\t};")
        w(f"\t\t\tname = {name};")
        w("\t\t};")

    core_settings = {
        "APPLICATION_EXTENSION_API_ONLY": "YES",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "DEFINES_MODULE": "YES",
        "DYLIB_COMPATIBILITY_VERSION": "1",
        "DYLIB_CURRENT_VERSION": "1",
        "DYLIB_INSTALL_NAME_BASE": "\"@rpath\"",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INSTALL_PATH": "\"$(LOCAL_LIBRARY_DIR)/Frameworks\"",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks @loader_path/Frameworks\"",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.unbound.app.core",
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "SKIP_INSTALL": "YES",
    }
    target_cfg(core_dbg, "Debug", core_settings)
    target_cfg(core_rel, "Release", core_settings)

    app_settings = {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "CODE_SIGN_ENTITLEMENTS": "Unbound/Unbound.entitlements",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "NO",
        "INFOPLIST_FILE": "Unbound/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks\"",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.unbound.app",
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
    }
    target_cfg(app_dbg, "Debug", app_settings)
    target_cfg(app_rel, "Release", app_settings)

    widget_settings = {
        "CODE_SIGN_ENTITLEMENTS": "UnboundWidget/UnboundWidget.entitlements",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "NO",
        "INFOPLIST_FILE": "UnboundWidget/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks\"",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.unbound.app.widget",
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "SKIP_INSTALL": "YES",
    }
    target_cfg(widget_dbg, "Debug", widget_settings)
    target_cfg(widget_rel, "Release", widget_settings)

    blocker_settings = {
        "CODE_SIGN_ENTITLEMENTS": "UnboundContentBlocker/UnboundContentBlocker.entitlements",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "NO",
        "INFOPLIST_FILE": "UnboundContentBlocker/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "\"$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks\"",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.unbound.app.contentblocker",
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "SKIP_INSTALL": "YES",
    }
    target_cfg(blocker_dbg, "Debug", blocker_settings)
    target_cfg(blocker_rel, "Release", blocker_settings)

    tests_settings = {
        "BUNDLE_LOADER": "\"$(TEST_HOST)\"",
        "GENERATE_INFOPLIST_FILE": "YES",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.unbound.app.tests",
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "TEST_HOST": "\"$(BUILT_PRODUCTS_DIR)/Unbound.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Unbound\"",
    }
    target_cfg(tests_dbg, "Debug", tests_settings)
    target_cfg(tests_rel, "Release", tests_settings)
    w("/* End XCBuildConfiguration section */")

    # XCConfigurationList
    w("/* Begin XCConfigurationList section */")
    for cl_id, d_id, r_id, label in [
        (proj_cfg_list, proj_dbg, proj_rel, "PBXProject"),
        (core_cfg_list, core_dbg, core_rel, "UnboundCore"),
        (app_cfg_list, app_dbg, app_rel, "Unbound"),
        (widget_cfg_list, widget_dbg, widget_rel, "UnboundWidget"),
        (blocker_cfg_list, blocker_dbg, blocker_rel, "UnboundContentBlocker"),
        (tests_cfg_list, tests_dbg, tests_rel, "UnboundTests"),
    ]:
        w(f"\t\t{cl_id} /* Build configuration list for {label} */ = {{isa = XCConfigurationList; buildConfigurations = ({d_id}, {r_id}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};")
    w("/* End XCConfigurationList section */")

    w("\t};")
    w(f"\trootObject = {proj_id} /* Project object */;")
    w("}")

    (PBX_DIR / "project.pbxproj").write_text("\n".join(lines) + "\n", encoding="utf-8")

    scheme_xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "2700" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{app_target_id}" BuildableName = "Unbound.app" BlueprintName = "Unbound" ReferencedContainer = "container:Unbound.xcodeproj"/>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference skipped = "NO">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{tests_target_id}" BuildableName = "UnboundTests.xctest" BlueprintName = "UnboundTests" ReferencedContainer = "container:Unbound.xcodeproj"/>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{app_target_id}" BuildableName = "Unbound.app" BlueprintName = "Unbound" ReferencedContainer = "container:Unbound.xcodeproj"/>
      </BuildableProductRunnable>
   </LaunchAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES"/>
</Scheme>
"""
    (SCHEMES_DIR / "Unbound.xcscheme").write_text(scheme_xml, encoding="utf-8")
    print("Generated Unbound.xcodeproj with native UnboundCore.framework")


if __name__ == "__main__":
    generate()
