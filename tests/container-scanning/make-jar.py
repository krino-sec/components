"""Writes an empty Java archive that says it is an old log4j-core, for Trivy to recognise."""

import sys
import zipfile

NAME = "META-INF/maven/org.apache.logging.log4j/log4j-core/pom.properties"
with zipfile.ZipFile(sys.argv[1], "w") as jar:
    jar.writestr(NAME, "groupId=org.apache.logging.log4j\nartifactId=log4j-core\nversion=2.14.1\n")
