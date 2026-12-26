"""Recreate the Xcode project using Python 3 standard library. Back up Xcode edits first."""
from pathlib import Path
import os, json, plistlib, re
os.chdir(Path(__file__).parent)
dest=Path('StillStudy.xcodeproj')
dest.mkdir(exist_ok=True)
def plist(path,data):
    Path(path).write_bytes(plistlib.dumps(data))
extensions={'Monitor':'com.apple.deviceactivity.monitor-extension','Shield':'com.apple.ManagedSettingsUI.shield-configuration-service','Action':'com.apple.ManagedSettings.shield-action-service'}
for folder in ['App',*extensions]:
    info=dict(CFBundleExecutable='$(EXECUTABLE_NAME)',CFBundleIdentifier='$(PRODUCT_BUNDLE_IDENTIFIER)',CFBundleInfoDictionaryVersion='6.0',CFBundleName='$(PRODUCT_NAME)',CFBundlePackageType='$(PRODUCT_BUNDLE_PACKAGE_TYPE)',CFBundleShortVersionString='$(MARKETING_VERSION)',CFBundleVersion='$(CURRENT_PROJECT_VERSION)',CFBundleDevelopmentRegion='$(DEVELOPMENT_LANGUAGE)',CFBundleDisplayName='Still Study' if folder=='App' else 'Still '+folder,StillGroup='$(STILL_GROUP)')
    if folder=='App':
        info.update(UILaunchScreen={},UIApplicationSceneManifest={'UIApplicationSupportsMultipleScenes':False,'UISceneConfigurations':{}},UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait','UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'],UIApplicationSupportsIndirectInputEvents=True)
    else:info.update(NSExtension=dict(NSExtensionPointIdentifier=extensions[folder],NSExtensionPrincipalClass='$(PRODUCT_MODULE_NAME).'+folder))
    plist(folder+'/Info.plist',info)
    plist(folder+'/Still.entitlements',{'com.apple.developer.family-controls':True,'com.apple.security.application-groups':['$(STILL_GROUP)']})
plist('App/PrivacyInfo.xcprivacy',{'NSPrivacyTracking':False,'NSPrivacyTrackingDomains':[],'NSPrivacyCollectedDataTypes':[],'NSPrivacyAccessedAPITypes':[{'NSPrivacyAccessedAPIType':'NSPrivacyAccessedAPICategoryUserDefaults','NSPrivacyAccessedAPITypeReasons':['CA92.1']}]})
objects={}
def obj(isa,**fields):
    uid='A%023X'%(len(objects)+10000)
    objects[uid]=dict(isa=isa,**fields)
    return uid
root=obj('PBXProject')
groups=[];refs={}
def file(folder,name,kind):
    refs[folder+'/'+name]=obj('PBXFileReference',lastKnownFileType=kind,path=name,sourceTree='<group>')
    return refs[folder+'/'+name]
cfg=file('','Identity.xcconfig','text.xcconfig')
groups.append(cfg)
for folder in ['App','Shared',*extensions,'Tests','UITests']:
    files=[]
    for path in sorted(Path(folder).glob('*')):
        kind={'.swift':'sourcecode.swift','.plist':'text.plist.xml','.entitlements':'text.plist.entitlements','.xcprivacy':'text.xml','.xcassets':'folder.assetcatalog'}.get(path.suffix)
        if kind:files.append(file(folder,path.name,kind))
    groups.append(obj('PBXGroup',children=files,path=folder,sourceTree='<group>'))
def configurations(settings,project=False):
    ids=[]
    for name in ['Debug','Release']:
        b=dict(settings)
        if project:b.update(SWIFT_OPTIMIZATION_LEVEL='-Onone' if name=='Debug' else '-O',ENABLE_TESTABILITY='YES' if name=='Debug' else 'NO',DEBUG_INFORMATION_FORMAT='dwarf' if name=='Debug' else 'dwarf-with-dsym')
        ids.append(obj('XCBuildConfiguration',name=name,buildSettings=b,**({'baseConfigurationReference':cfg} if project else {})))
    return obj('XCConfigurationList',buildConfigurations=ids,defaultConfigurationIsVisible=0,defaultConfigurationName='Release')
def phase(kind,files,**extra):
    return obj('PBX'+kind+'BuildPhase',buildActionMask=2147483647,runOnlyForDeploymentPostprocessing=0,files=files,**extra)
def build(ref,**opts):return obj('PBXBuildFile',fileRef=ref,**opts)
targets={};products={}
for folder in [*extensions,'App','Tests','UITests']:
    app=folder=='App';ext=folder in extensions
    name='StillStudy' if app else folder
    suffix='app' if app else 'appex' if ext else 'xctest'
    product=obj('PBXFileReference',explicitFileType='wrapper.application' if app else 'wrapper.app-extension' if ext else 'wrapper.cfbundle',includeInIndex=0,path=name+'.'+suffix,sourceTree='BUILT_PRODUCTS_DIR')
    products[folder]=product
    source=[build(v) for k,v in refs.items() if k.endswith('.swift') and (k.startswith(folder+'/') or (folder in ('Monitor','Shield','App') and k.startswith('Shared/')))]
    assets=[build(refs['App/'+p]) for p in ['Assets.xcassets','PrivacyInfo.xcprivacy']] if app else []
    phases=[phase('Sources',source),phase('Frameworks',[]),phase('Resources',assets)]
    if app:phases.append(phase('CopyFiles',[build(products[k],settings=dict(ATTRIBUTES=['RemoveHeadersOnCopy'])) for k in extensions],dstPath='',dstSubfolderSpec=13,name='Embed App Extensions'))
    deps=[]
    for key in (list(extensions) if app else [] if ext else ['App']):
        proxy=obj('PBXContainerItemProxy',containerPortal=root,proxyType=1,remoteGlobalIDString=targets[key],remoteInfo=objects[targets[key]]['name'])
        deps.append(obj('PBXTargetDependency',target=targets[key],targetProxy=proxy))
    opts=dict(PRODUCT_NAME=name,PRODUCT_BUNDLE_IDENTIFIER='$(STILL_BASE)'+('' if app else '.'+folder.lower()),CODE_SIGN_STYLE='Automatic',LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks','@executable_path/../../Frameworks'])
    if app or ext:opts.update(INFOPLIST_FILE=folder+'/Info.plist',CODE_SIGN_ENTITLEMENTS=folder+'/Still.entitlements')
    else:opts.update(GENERATE_INFOPLIST_FILE='YES')
    if app:opts.update(ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon')
    if ext:opts.update(APPLICATION_EXTENSION_API_ONLY='YES',SKIP_INSTALL='YES')
    if folder=='Tests':opts.update(TEST_HOST='$(BUILT_PRODUCTS_DIR)/StillStudy.app/StillStudy',BUNDLE_LOADER='$(TEST_HOST)')
    if folder=='UITests':opts.update(TEST_TARGET_NAME='StillStudy')
    typ='application' if app else 'app-extension' if ext else 'bundle.unit-test' if folder=='Tests' else 'bundle.ui-testing'
    targets[folder]=obj('PBXNativeTarget',buildConfigurationList=configurations(opts),buildPhases=phases,buildRules=[],dependencies=deps,name=name,productName=name,productReference=product,productType='com.apple.product-type.'+typ)
prod=obj('PBXGroup',name='Products',children=list(products.values()),sourceTree='<group>')
main=obj('PBXGroup',children=groups+[prod],sourceTree='<group>')
project=configurations(dict(SDKROOT='iphoneos',SUPPORTED_PLATFORMS='iphoneos iphonesimulator',SUPPORTS_MACCATALYST='NO',TARGETED_DEVICE_FAMILY='1',SWIFT_VERSION='5.0',IPHONEOS_DEPLOYMENT_TARGET='17.0',MARKETING_VERSION='1.0',CURRENT_PROJECT_VERSION='1',CLANG_ENABLE_MODULES='YES',SWIFT_EMIT_LOC_STRINGS='YES'),True)
objects[root].update(attributes=dict(BuildIndependentTargetsInParallel='YES',LastUpgradeCheck='1600'),developmentRegion='en',knownRegions=['en','Base'],hasScannedForEncodings=0,mainGroup=main,productRefGroup=prod,buildConfigurationList=project,compatibilityVersion='Xcode 14.0',projectDirPath='',projectRoot='',targets=[targets['App']]+[v for k,v in targets.items() if k!='App'])
def fmt(o):
    if type(o)==dict:return '{\n'+'\n'.join(k+' = '+fmt(v)+';' for k,v in o.items())+'\n}'
    if type(o)==list:return '(\n'+''.join(fmt(v)+',\n' for v in o)+')'
    return str(o) if re.fullmatch('[a-zA-Z0-9_.]+',str(o)) else json.dumps(o)
(dest/'project.pbxproj').write_text('// !$*UTF8*$!\n'+fmt(dict(archiveVersion=1,classes={},objectVersion=56,objects=objects,rootObject=root))+'\n')
def ref(key):
    return '<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="'+targets[key]+'" BuildableName="'+objects[products[key]]['path']+'" BlueprintName="'+objects[targets[key]]['name']+'" ReferencedContainer="container:StillStudy.xcodeproj"/>'
scheme=dest/'xcshareddata/xcschemes'
scheme.mkdir(parents=True,exist_ok=True)
(scheme/'StillStudy.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref('App')}</BuildActionEntry>
</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables>
<TestableReference skipped="NO">{ref('Tests')}</TestableReference>
<TestableReference skipped="NO">{ref('UITests')}</TestableReference>
</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref('App')}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref('App')}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''')
