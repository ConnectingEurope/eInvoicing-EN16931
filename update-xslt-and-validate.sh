#!/bin/sh
if [ -n "${JAVA_HOME+1}" ]; then
  echo "JAVA_HOME is set to $JAVA_HOME"
else
  export JAVA_HOME=/Library/Java/JavaVirtualMachines/temurin-21.jdk/Contents/Home
  export PATH=/opt/apache-maven-3.9.9/bin:"$PATH"
fi

# The ph-schematron command line client as Docker image
SCH_IMAGE=phelger/schematron:latest
SCH_HEADER="Schematron version 1.3.17.1 - Last update: 2026-12-21"

# Run the ph-schematron command line client on the current directory
sch() {
  docker run --rm -v "$PWD:/data" --user "$(id -u):$(id -g)" "$SCH_IMAGE" "$@"
}

# get the latest version of the image
docker pull "$SCH_IMAGE" || exit 1

# preprocess first - catches errors quicker
sch preprocess --keep-titles --sch-header "$SCH_HEADER" -s cii/schematron/EN16931-CII-validation.sch -o cii/schematron/preprocessed/EN16931-CII-validation-preprocessed.sch || exit 1
sch preprocess --keep-titles --sch-header "$SCH_HEADER" -s edifact/schematron/EN16931-EDIFACT-validation.sch -o edifact/schematron/preprocessed/EN16931-EDIFACT-validation-preprocessed.sch || exit 1
sch preprocess --keep-titles --sch-header "$SCH_HEADER" -s ubl/schematron/EN16931-UBL-validation.sch -o ubl/schematron/preprocessed/EN16931-UBL-validation-preprocessed.sch || exit 1

# convert to XSLT
sch convert --show-progress --xslt-header "$SCH_HEADER" -o cii/xslt cii/schematron/preprocessed || exit 1
sch convert --show-progress --xslt-header "$SCH_HEADER" -o ubl/xslt ubl/schematron/preprocessed || exit 1
sch convert --show-progress --xslt-header "$SCH_HEADER" -o edifact/xslt edifact/schematron/preprocessed || exit 1

# adopt filenames
rm cii/xslt/EN16931-CII-validation.xslt
mv cii/xslt/EN16931-CII-validation-preprocessed.xslt cii/xslt/EN16931-CII-validation.xslt 
rm edifact/xslt/EN16931-EDIFACT-validation.xslt
mv edifact/xslt/EN16931-EDIFACT-validation-preprocessed.xslt edifact/xslt/EN16931-EDIFACT-validation.xslt 
rm ubl/xslt/EN16931-UBL-validation.xslt
mv ubl/xslt/EN16931-UBL-validation-preprocessed.xslt ubl/xslt/EN16931-UBL-validation.xslt 

# Add license headers to all relevant files (requires Java 21+)
mvn -f pom-license.xml license:format || exit 1

# validate afterwards
sch validate -e xslt -s cii/xslt/EN16931-CII-validation.xslt cii/examples || exit 1
#sch validate -e xslt -s edifact/xslt/EN16931-EDIFACT-validation.xslt edifact/examples || exit 1
sch validate -e xslt -s ubl/xslt/EN16931-UBL-validation.xslt ubl/examples || exit 1

echo "Successfully done"
