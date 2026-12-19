from pathlib import Path
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
mobile = root / 'mobile'

if (mobile / 'android').exists():
    raise SystemExit('Android project already exists.')
flutter = shutil.which('flutter')
if flutter is None:
    raise SystemExit('Add the Flutter SDK bin folder to PATH and try again.')

# Generate the Android project separately to preserve the app source.
with tempfile.TemporaryDirectory() as temporary:
    project = Path(temporary) / 'medigo'
    subprocess.run([
        flutter, 'create', '--no-pub', '--platforms=android',
        '--org=np.medigo', '--project-name=medigo', str(project),
    ], check=True)
    shutil.copytree(project / 'android', mobile / 'android')
    shutil.copy(project / '.metadata', mobile / '.metadata')

app = mobile / 'android/app'
manifest = app / 'src/main/AndroidManifest.xml'
content = manifest.read_text(encoding='utf-8')
content = content.replace(
    '<application',
    '<uses-permission android:name="android.permission.INTERNET" />\n'
    '    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />\n'
    '    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />\n'
    '    <application',
    1,
).replace('android:label="medigo"', 'android:label="MediGO"')
content = content.replace(
    '</application>',
    '    <meta-data android:name="com.google.android.geo.API_KEY" '
    'android:value="${MEDIGO_MAPS_KEY}" />\n    </application>',
    1,
)
manifest.write_text(content, encoding='utf-8')

gradle = app / 'build.gradle.kts'
content = gradle.read_text(encoding='utf-8')
gradle.write_text(content.replace(
    '    defaultConfig {',
    '    defaultConfig {\n'
    '        manifestPlaceholders["MEDIGO_MAPS_KEY"] = '
    'providers.environmentVariable("MEDIGO_MAPS_KEY").orElse("DISABLED").get()',
    1,
), encoding='utf-8')

debug = app / 'src/debug/AndroidManifest.xml'
debug.write_text(
    '<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <application android:usesCleartextTraffic="true" />\n'
    '</manifest>\n',
    encoding='utf-8',
)

print('Android files ready. Run flutter pub get inside mobile.')
