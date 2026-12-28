@echo off

rem The ph-schematron command line client as Docker image
set SCH_IMAGE=phelger/schematron:latest
set SCH_HEADER="Schematron version 1.3.17.1 - Last update: 2026-12-21"
set SCH=docker run --rm -v "%CD%:/data" %SCH_IMAGE%

rem get the latest version of the image
docker pull %SCH_IMAGE%
if errorlevel 1 goto error

rem preprocess first - catches errors quicker
%SCH% preprocess --keep-titles --sch-header %SCH_HEADER% -s cii/schematron/EN16931-CII-validation.sch -o cii/schematron/preprocessed/EN16931-CII-validation-preprocessed.sch
if errorlevel 1 goto error
%SCH% preprocess --keep-titles --sch-header %SCH_HEADER% -s edifact/schematron/EN16931-EDIFACT-validation.sch -o edifact/schematron/preprocessed/EN16931-EDIFACT-validation-preprocessed.sch
if errorlevel 1 goto error
%SCH% preprocess --keep-titles --sch-header %SCH_HEADER% -s ubl/schematron/EN16931-UBL-validation.sch -o ubl/schematron/preprocessed/EN16931-UBL-validation-preprocessed.sch
if errorlevel 1 goto error

rem convert to XSLT - takes forever
%SCH% convert --show-progress --xslt-header %SCH_HEADER% -o cii/xslt cii/schematron/preprocessed
if errorlevel 1 goto error
%SCH% convert --show-progress --xslt-header %SCH_HEADER% -o ubl/xslt ubl/schematron/preprocessed
if errorlevel 1 goto error
%SCH% convert --show-progress --xslt-header %SCH_HEADER% -o edifact/xslt edifact/schematron/preprocessed
if errorlevel 1 goto error

rem adopt filenames
del "cii\xslt\EN16931-CII-validation.xslt"
move "cii\xslt\EN16931-CII-validation-preprocessed.xslt" "cii\xslt\EN16931-CII-validation.xslt" 
if errorlevel 1 goto error

del "edifact\xslt\EN16931-EDIFACT-validation.xslt"
move "edifact\xslt\EN16931-EDIFACT-validation-preprocessed.xslt" "edifact\xslt\EN16931-EDIFACT-validation.xslt" 
if errorlevel 1 goto error

del "ubl\xslt\EN16931-UBL-validation.xslt"
move "ubl\xslt\EN16931-UBL-validation-preprocessed.xslt" "ubl\xslt\EN16931-UBL-validation.xslt" 
if errorlevel 1 goto error

rem Add license headers to all relevant files
call mvn -f pom-license.xml license:format
if errorlevel 1 goto error

rem validate afterwards
%SCH% validate -e xslt -s cii/xslt/EN16931-CII-validation.xslt cii/examples
if errorlevel 1 goto error
rem %SCH% validate -e xslt -s edifact/xslt/EN16931-EDIFACT-validation.xslt edifact/examples
rem if errorlevel 1 goto error
%SCH% validate -e xslt -s ubl/xslt/EN16931-UBL-validation.xslt ubl/examples
if errorlevel 1 goto error

echo Successfully done
goto end

:error
pause

:end
