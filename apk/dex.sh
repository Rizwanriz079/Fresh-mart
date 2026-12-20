source env.sh
java -m jdk.compiler/com.sun.tools.javac.Main -source 11 -target 11 -proc:none -cp "$platform:build/embedding.jar:$(echo deps/*.jar | tr " " ":")" -d build/classes MainActivity.java $(find build/java -name '*.java')
(cd build/classes && zip -qr ../app.jar .)
"$bt/d8" --release --min-api 26 --lib "$platform" --output build/dex build/{app,embedding}.jar deps/*.jar
