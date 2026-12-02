Include PXW.Tools.Styles.macros

Class PXW.Tools.DEV.HTML.bnf Extends PXW.Tools.DEV.HTML.output
{

Property Analyser As PXW.DEV.BNF.Analyse.COS;

/// Used when looking at routines
Property ThisLabel As %String;

/// CLS,INT,INC
Property ThisType As %String;

/// Property/method etc
Property ThisItemType As %String;

/// Set HiliteLabel to the name of the label you are trying to look at
Property HiliteLabel As %String;

/// If HiliteLabel is set then set this to the relative line numer you want to highlight
Property HilitePlus As %Integer;

Property ClassServer As PXW.DEV.Dictionary.ClassDefinitionObject;

/// Set to 1 if embedded SQL should get formatted.
Property FormatEmbeddedSQl As %Boolean [ InitialExpression = 1 ];

/// maintained by xml elements
Property XMLPath As %String;

/// Reset this when starting a completely new SQL 
/// It will end up containing all the analysis of the sql, including sub-queries and "WITH"s
Property SqlProgramAnalyser As PXW.DEV.BNF.Analyse.SQL;

Property PythonAnalyser As PXW.DEV.BNF.Analyse.Python;

Property commentid As %Integer;

Property xrefCounts As %Integer [ MultiDimensional ];

property classIsAbstract as %Boolean;

property ClassCommentsAsDocumentation as %Boolean [ InitialExpression =0];

Method OutputKeywordCommentAsDocumentation(SourceElement As PXW.DEV.Element, Output commentid As %String,CommentDestinationElement as PXW.DEV.Element="")
{
    
    if ..ClassCommentsAsDocumentation {
        Set commentid=""
        if CommentDestinationElement="" set CommentDestinationElement=SourceElement
        /* This does not work how I want yet, it needs to do all the stuff that documatic does, can I just call that or do I need to write my own? */
        Set keywordatom=SourceElement.FirstAtom()
        Set textA=keywordatom.getComment()
        If textA'="" {
            Set text=textA.ToString()
            Set text=$REPLACE(text,"///","")
            Set ..commentid=..commentid+1
            Set commentid="comment"_..commentid
            do ..wrapElementHTML(CommentDestinationElement,"<div class=""DOCBOOK"">"_text_"</div>","")

            Do keywordatom.clearComment()
            Set keywordatom.whitespace=""
            ; The BR is there because we have cleared all the comments and whitespace, but we still need to go onto the next line.
            do ..wrapElementHTML(SourceElement,"<br><hr>","")
        } Else {
            Set commentid=""
            Do keywordatom.clearComment()
            Set keywordatom.whitespace=""
             do ..wrapElementHTML(SourceElement,"<br><hr>","")
        }
    }
    ;*/
}

Method begin()
{
    ;s %outputhtml=""
	Do ..output("<pre>")
}

Method end()
{
	Do ..output("</pre>")
    ;w:$g(%outputhtml)'="" %outputhtml s %outputhtml=""
}

Method middle(element As PXW.DEV.Element)
{
    Do ..resetWrappers()
    ; can't do this here as the ENTIRE class will be analysed all at once
    ;i $isobject(..Analyser) d ..Analyser.middle(element)
    Do ..writeElement(element)
}

Method GetXrefCount(ItemKey2 As %String, CallType As %String) As %Integer
{
    $$$DEBUGMethodBegin
    If '$DATA(..xrefCounts(..This)) {
        ; I think that in most cases its faster to call this once and
        ; gather all the counts in one go rather than many smaller calls
        ; to the getcount method
        Do ##class(PXW.Xref.Queries).GetCountsSummary(%NS,..ThisType,..This,.results)
        Merge ..xrefCounts(..This)=results
    } 
    If ItemKey2="",CallType="" {
        Set count=+$GET(..xrefCounts(..This))
    } ElseIf CallType="" {
        Set ik2=$$$SQLUPPER(ItemKey2)
        Set count=+$GET(..xrefCounts(..This,ik2))
    } Else {
        Set ik2=$$$SQLUPPER(ItemKey2),ct=$$$SQLUPPER(CallType)
        Set count=+$GET(..xrefCounts(..This,ik2,ct))
    }
    $$$DEBUGMethodEnd
    Quit count
}


Method writeElement(element As PXW.DEV.Element)
{
    $$$DEBUGMethodBegin
    Set oldXMLPath=..XMLPath
    Do ##super(.element)
    Set ..XMLPath=oldXMLPath 
    $$$DEBUGMethodEnd
}

Method writeElementBNF1(element As PXW.DEV.Element)
{
    $$$DEBUGMethodBegin
    Set input=element.ToString()
    If input["::=" {
       	Set parser=##class(PXW.DEV.BNF.Compilers.BNF1safe).%New()
    } Else {
        ; try different parser
        Set parser=##class(PXW.DEV.BNF.Compilers.BNF2safe).%New()
    }    
    Set parser.stream=##class(PXW.DEV.InputStream).NewString(element.ToString())
    Set subElement=##class(PXW.DEV.Element).%New()
    If parser.File(subElement) {
    	Do ..wrapElementBNF1Loop(subElement)
        Do element.partsClear()
        Do element.AddPart(subElement)
    } Else {

    }
    $$$DEBUGMethodEnd
}

Method wrapElementBNF1Loop(element As PXW.DEV.Element)
{
    $$$DEBUGMethodBegin
    If element.type="Definition" {
        Set labatom=element.FirstAtom()
        Set lab=labatom.value
        If lab=..HiliteLabel {
            Do ..wrapAtomHTML(labatom,"<a name='Bookmark' class="""_$$$classHilite_""">","</a>")
            If ..HilitePlus'="" Set ..HiLiteLine=labatom.line+..HilitePlus
        } Else {
            Set labname=$TRANSLATE("LAB"_..ThisMethod_lab,"$^%_","")
            Do ..wrapAtomHTML(labatom,"<a id="""_labname_""" class="""_$$$classLabelDef_""" name="""_labname_""">","</a>")
            Do ..AddToIndex(..ThisMethod_" : "_lab,"XDataName",labname)
        }
    }

   If element.type="Call" {
        Set atom=element.FirstAtom()
        Set lab=atom.value
        Set labname=$TRANSLATE("LAB"_..ThisMethod_lab,"$^%_","")
        Do ..wrapAtomHTML(atom,"<a onclick='HiliteElement("""_labname_""");'  class="""_$$$classLabel_""" href=""#"_labname_""">","</a>")
    }
    Set akey=""
    For  {
        Set a=element.partsGetNext(.akey)
        Quit:akey=""

        If a.IsElement {
            Do ..wrapElementBNF1Loop(a)
        }
    }
    $$$DEBUGMethodEnd
}

Method writeCDEFIncludeName(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="IncludeName")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<a class="""_$$$classProgramName_""" href="""_..HREFToInclude(element.ToString(0))_""">","</a>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFOneClassMember(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="OneClassmember")
{
    #dim itemE as PXW.DEV.Element
    ; a class memeber element is like this:
    ;         Element=OneClassmember PXW.DEV.BNF.Element @1835 
    ; item(e)=.Element=ClassMethod PXW.DEV.BNF.Element @1893
    ; typeA  =..type=keyword:/UdlStatement/ClassDefinition/ClassMemberSection/ClassMemberList/OneClassmember/ClassMethod
    ;         .. Method
    ; nameE   ..Element=MethodName PXW.DEV.BNF.Element @1910
    ;         ...Element=ClassItemIdentifier PXW.DEV.BNF.Element @1946
    $$$DEBUGMethodBegin
    Set itemE=element.partsGetAt(1)
    Set typeA=itemE.partsGetAt(1)
    Set ..ThisItemType=typeA.ToString(0)
    Set nameE=itemE.partsGetAt(2)
    ;do element.write()
    If $LISTFIND($LISTBUILD("PropertyName","MethodName","ClassParameterName","IndexName","TriggerName","ForeignkeyName","StorageName","QueryName","XdataName"),nameE.type) {
        Set name=nameE.ToString(0)
        Set anchor="anchor"_name_nameE.type
        Set ..ThisMethod=name
        If ..BookMark'="",$$$UPPER(name)=$$$UPPER(..BookMark) {
            Do ..wrapElementHTML(nameE,"<span id="""_anchor_"SPAN"" class="""_$$$classHilite_""">","</span>") 
            Set anchor="bookmark" ;
        } Else {
            Do ..wrapElementHTML(nameE,"<span id="""_anchor_"SPAN"">","</span>")
        }
        
        Do ..AddToIndex(name,nameE.type,anchor,..ThisItemType)
        
        Do ..wrapElementHTML(element,"<a name="""_anchor_"""></a>","") ; anchor goes before the member (ie before the comment)
        ;do ..OutputKeywordCommentAsDocumentation(element,.commentid)

        Do ..wrapElementHTML(element,"<span class=CDEFOneClassMember>","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassReference(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassReference,ClassName")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<a class="_$$$classProgramName_" href="""_..HREFToClass(element.ToString(0))_""">","</a>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method checkCDEFClassAttribute(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassAttribute")
{
	;<span title="2516:CDEFKeyword:/UdlStatement/ClassDefinition/ClassAttributes/ClassAttributeList/ClassAttribute/AttributeAbstract">Abstract</span>
	$$$DEBUGMethodBegin
	Set attribE=element.findFirstElementByType("AttributeAbstract")
	If $ISOBJECT(attribE) {
		Set ..classIsAbstract=1
	}
	$$$DEBUGMethodEnd
	Quit ""
}

Method writeCDEFClassDefinition(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassDefinition")
{
    $$$DEBUGMethodBegin
    Set keywordatom=element.FirstAtom()
    set body=element.findFirstElementByType("ClassMemberSection")
    Do ..OutputKeywordCommentAsDocumentation(element,.commentid,body)
    ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This)
    Set count=..GetXrefCount("","")
    Set menu="<div class="""_$$$classLensMenu_" nocopy"">"
    Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,)_""">Xref ("_count_") </a>"
    ;Set overriddenby=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,"_class","_Extends")
    Set overriddenby=..GetXrefCount("_class","_Extends")
    If overriddenby>0 {
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,"","_Extends")_""">Extended ("_overriddenby_") </a>"
    }
    Set menu=menu_"</div>"
    Do ..wrapAtomHTML(keywordatom,menu,"")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFAttributeViewQuery(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="AttributeViewquery")
{
    $$$DEBUGMethodBegin
    Set ..SqlProgramAnalyser=""
    Set queryE=element.findFirstElementByType("ClassQueryBody")
    If $ISOBJECT(queryE) {
        If ..FormatEmbeddedSQl {
            s formatter=##class(PXW.DEV.BNF.Format.SQL).%New()
            d formatter.formatElement(queryE)
        }
        Do ..wrapElementHTML(queryE,"<div class="""_$$$classIndent_""">","</div>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassProperty(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassProperty,ClassRelationship")
{
    $$$DEBUGMethodBegin
    if ..ClassCommentsAsDocumentation {
        set dummy=##class(PXW.DEV.Element).%New("dummy")
        do element.AddPart(dummy)
        do ..OutputKeywordCommentAsDocumentation(element,,dummy)
    }
    Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("PropertyName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_" nocopy"">"
        Set overrides=..ClassServer.GetPropertyOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassParameter(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassParameter")
{
    $$$DEBUGMethodBegin
    
    if ..ClassCommentsAsDocumentation {
        set dummy=##class(PXW.DEV.Element).%New("dummy")
        do element.AddPart(dummy)
        do ..OutputKeywordCommentAsDocumentation(element,,dummy)
    }


    Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("ClassParameterName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_"  nocopy"">"
        Set overrides=..ClassServer.GetParameterOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassMethod(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassClassMethod")
{
    $$$DEBUGMethodBegin
    set body=element.findFirstElementByType("MethodBodyCurly")
    do ..OutputKeywordCommentAsDocumentation(element,.commentid,body)
    Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("MethodName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_"  nocopy"">"
        Set overrides=..ClassServer.GetMethodOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassClientMethod(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassClientMethod")
{
    $$$DEBUGMethodBegin
    set body=element.findFirstElementByType("JavascriptCodeBlockCurly")
    do ..OutputKeywordCommentAsDocumentation(element,.commentid,body)
    /*Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("MethodName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_"  nocopy"">"
        Set overrides=..ClassServer.GetMethodOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }*/
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFMethod(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassMethod")
{
    $$$DEBUGMethodBegin
    Do ..writeCDEFClassMethod(element)
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassTrigger(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassTrigger")
{
    $$$DEBUGMethodBegin
    set body=element.findFirstElementByType("TriggerCodeBlockCurly")
    do ..OutputKeywordCommentAsDocumentation(element,.commentid,body)
    /*Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("MethodName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_"  nocopy"">"
        Set overrides=..ClassServer.GetMethodOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }*/
    $$$DEBUGMethodEnd
    Quit ""
}


Method writeCDEFJavascriptCodeBlock(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="JavascriptCodeBlock")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<div><span class='EmbeddedJS'>","</span></div>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassQuery(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassQuery")
{
    $$$DEBUGMethodBegin
    set body=element.findFirstElementByType("ClassQueryBodyCurly")
    do ..OutputKeywordCommentAsDocumentation(element,.commentid,body)

    Set ..SqlProgramAnalyser=""
    Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("QueryName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_" nocopy"">"
        ; not sure if/how I recognise overridden QUERIES
        /*Set overrides=..ClassServer.GetPropertyOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }*/
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassQueryBody(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassQueryBody")
{
    $$$DEBUGMethodBegin
    ; not working
    ;Set formatter=##class(PXW.DEV.BNF.Format.SQL).%New()
    ;Do formatter.formatElement(element)
    Do ..wrapElementHTML(element,"<span class='EmbeddedSQL'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFVariablePublic(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="VariablePublic")
{
    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariable
    Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" fetchid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFVariableSet(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="VariableSet")
{
    #dim strElement as PXW.DEV.Element
    
    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariableSet
    If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(variablename) Set cssclass=$$$classVariableParameterSet
    Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" varid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

/// NOTE: this is a special hand coded type of Xdata (see Run.ClassDefinition)
Method writeCDEFXdataSql(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XdataSql")
{
    $$$DEBUGMethodBegin
    Set ..SqlProgramAnalyser=""
    Do ..wrapElementHTML(element,"<span class='EmbeddedSQL'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

/*Method writeCDEFXdataXml(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XdataXml")
{
    $$$DEBUGMethodBegin
    set formatter=##class(PXW.DEV.BNF.Format.XML).%New()
    do formatter.formatElement(element)
    $$$DEBUGMethodEnd
    Quit ""
}
*/
Method writeCDEFIndex(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassIndex")
{
    $$$DEBUGMethodBegin
    if ..ClassCommentsAsDocumentation {
        set dummy=##class(PXW.DEV.Element).%New("dummy")
        do element.AddPart(dummy)
        do ..OutputKeywordCommentAsDocumentation(element,,dummy)
    }
    Set keywordatom=element.FirstAtom()
    Set nameelement=element.findFirstElementByType("IndexName")
    If $ISOBJECT(nameelement) {
        Set name=nameelement.ToString(0)
        ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"CLS",..This,name)
        Set count=..GetXrefCount(name,"")
        Set menu="<div class="""_$$$classLensMenu_" nocopy"">"
        ; not sure if indices even can be overridden
        /*Set overrides=..ClassServer.GetPropertyOverrides(..This_"||"_name)
        If overrides'="" {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_..HREFToClass(overrides,name)_""">Override </a>"
        }*/
        Set overriddenby=..GetXrefCount(name,"_Override")
        If overriddenby>0 {
            Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name,"_Override")_""">Overridden ("_overriddenby_") </a>"
        }
        Set menu=menu_"<a title='This does NOT show where its used as a index in SQL, only where its used as Unique Open method' class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS",..This,name)_""">Xref ("_count_") </a>"
        Set menu=menu_"</div>"
        Do ..wrapAtomHTML(keywordatom,menu,"")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFIndexPropertyList(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="IndexPropertyList")
{
    #dim ClassItemIdentifierE as PXW.DEV.Element
    $$$DEBUGMethodBegin
    Do element.findElementsXPath("IndexProperty/Fieldname/PropertyReference/ClassItemIdentifier",.props)
    If $ISOBJECT(props) {
        For i=1:1:props.Count() {
            Set ClassItemIdentifierE=props.GetAt(i)
            Set name=ClassItemIdentifierE.ToString(0)
            Do ..wrapElementHTML(ClassItemIdentifierE,"<a href="""_..HREFToClass(..This,name)_""">","</a>")
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFStorageXml(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="StorageXml")
{
    $$$DEBUGMethodBegin
    ;do element.write()
    Set formatter=##class(PXW.DEV.BNF.Format.CDefXML).%New()
    Set formatter.indent=1
    Do formatter.formatElement(element)
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFTypeClassReference(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="TypeClassReference")
{
    /*
    Element=TypeClassReference PXW.DEV.BNF.Element @134
    .Element=ClassReference PXW.DEV.BNF.Element @310
    ..type=ClassReference:
    .. %String
    .Element=TypeParameters PXW.DEV.BNF.Element @208
    ..type=punctuation:
    .. (
    ..Element=TypeParametersList PXW.DEV.BNF.Element @86
    ...Element=TypeParameterItem PXW.DEV.BNF.Element @385
    ....Element=ClassItemIdentifier PXW.DEV.BNF.Element @347
    .....type=ClassItemIdentifier:
    ..... MAXLEN
    ....type=punctuation:
    .... =
    ....Element=Number PXW.DEV.BNF.Element @309
    .....type=Number:
    ..... 1
    ..type=punctuation:
    .. )
    */
    $$$DEBUGMethodBegin
    Set crefE=element.findFirstElementByType("ClassReference",0)
    If $ISOBJECT(crefE) {
        Set class=crefE.ToString(0)
    
        Set paramE=element.findFirstElementByType("TypeParameters",0)
        If $ISOBJECT(paramE) {
            Do paramE.findElementsByType("ClassItemIdentifier",.list,2)
            For i=1:1:list.Count() {
                Set itemE=list.GetAt(i)
                If $LISTFIND($LISTFROMSTRING("Property","Relationship"),..ThisItemType) {
                    Do ..wrapElementHTML(itemE,"<a href="""_..HREFToClass(..This,..ThisMethod,itemE.ToString(0))_""">","</a>")
                } Else {
                    Do ..wrapElementHTML(itemE,"<a href="""_..HREFToClass(class,itemE.ToString(0))_""">","</a>")
                }
            }
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFOneClassMember2(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="OneClassmember")
{
    $$$DEBUGMethodBegin
    Set ..Analyser=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"COS")
    Set ..Analyser.This=..This
    Set ..Analyser.ThisMethod=..ThisMethod
    Set ..Analyser.ClassServer=..ClassServer
    Set ..Analyser.ClassIsAbstract=..classIsAbstract
    Do ..Analyser.checkElement(element)

    Set akey=""
    For  {
        Set akey=$ORDER(..Analyser.ElementWarnings(akey),1,line)
        Quit:akey=""
        Do ..wrapObjectRefHTML(akey,"<span class="""_$$$classWarning_""" title="""_$ZCONVERT(line,"O","HTML")_""">","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassItemIdentifier(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassItemIdentifier")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class="_$$$classProgramLabel_">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFFormalSpecList(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="FormalSpecList")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class="""_$$$classFormalSpecList_""">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFFormalSpecItem(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="FormalSpecItem")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element," <span class="""_$$$classFormalSpecItem_""">","</span>") ; note the space BEFORE the span starts, ensures the new item wraps onto next line if necessary
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFClassXdata(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassXdata")
{
    $$$DEBUGMethodBegin
    Set nameE=element.findFirstElementByType("XdataName")
    If $ISOBJECT(nameE) {
        Set name=nameE.ToString(0)
        Set ..XMLPath=..XMLPath_"/"_name
    }
    $$$DEBUGMethodEnd
    Quit ""
}

/*
method writeCDEFXdataName(element As PXW.DEV.BNF.Elements.ClassDefinition) AS PXW.DEV.BNF.Compilers.elementHandler(Type="XdataName")
{
    Set ..XMLPath=..XMLPath_"/"_element.ToString(0)
    q ""
}
*/
Method writeCDEFXmlData(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XmlData")
{
    $$$DEBUGMethodBegin
    Set tagnameE=element.findFirstElementByType("XmlTagName",1)
    If $ISOBJECT(tagnameE) {
        Set ..XMLPath=..XMLPath_"/"_tagnameE.ToString(0)
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFXmlTagName(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XmlTagName")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='XMLTag' title="""_..XMLPath_""">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFXmlAttribute(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XmlAttribute")
{
    $$$DEBUGMethodBegin
    Set attnameE=element.findFirstElementByType("XmlAttributeName")
    If $ISOBJECT(attnameE) {
        Set ..XMLPath=..XMLPath_"/"_attnameE.ToString(0)
        Do ..wrapElementHTML(attnameE,"<span class='XMLAttribute'>","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFXmlAttributeValue(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XmlAttributeValue")
{
    $$$DEBUGMethodBegin
    If ..XMLPath="/UrlMap/Routes/Route/Call" {
        Set callname=element.ToString(0)
        Set callname=$TRANSLATE(callname,"'""","") ; get rid of quotes
        Do ..wrapElementHTML(element,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(..This,callname)_""">","</a>")
    } Else {
        Do ..wrapElementHTML(element,"<span class='XMLTag' title="""_..XMLPath_""">","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCDEFXmlCdataText(element As PXW.DEV.BNF.Elements.ClassDefinition) As PXW.DEV.BNF.Compilers.elementHandler(Type="XmlCdataText")
{
    $$$DEBUGMethodBegin
    If ..XMLPath="/file/bnf/data" {
        Do ..writeElementBNF1(element)
    }
    $$$DEBUGMethodEnd
    Quit ""
}

/*
method writeCDEF(element As PXW.DEV.BNF.Elements.ClassDefinition) AS PXW.DEV.BNF.Compilers.elementHandler(Type="")
{

    q ""
}
*/
Method writeCOSVariableTypes(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="Variable,VariableSet,ObjectVariable")
{
    ; known variable
    $$$DEBUGMethodBegin 
    Set variablename=element.ToStringAtomsOnly(0)

    ; variable could be something like {*} or {field}  so the name above (using atoms only) will not find anything
    ; don't worry about that at the moment!
    If variablename'="",$ISOBJECT(..Analyser) {        
        ; when working out a type use the #DIM type if there is one
        ;Set classname=$GET(..Analyser.DimmedTypes(variablename))
        ;If classname="" Set classname=$GET(..Analyser.VariablesTypes(variablename))
        Set classname=$GET(..Analyser.VariablesTypesElement(+element))
        If classname'="" Do ..FollowObjectChainForType(element,classname)

        ; treat %parameter("xxx") as a parameter
        If ..Analyser.CodeMode="OBJECTGENERATOR",variablename="%parameter" {
            Set arrayE=element.findFirstElementByType(("ArrayParameterList"),0)
            If $ISOBJECT(arrayE) {
                Set parameter=..Analyser.SimplifySubscripts(arrayE)
                ; is the paremeter a string
                If parameter?1"""".AN1"""" {
                    Do ..wrapElementHTML(arrayE,"<a href="""_..HREFToClass(..This,$TRANSLATE(parameter,"""",""))_""">","</a>")
                }
            }
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSVariable(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="Variable,VariableNodef")
{
    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariable
    If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(variablename) Set cssclass=$$$classVariableParameter
    Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" fetchid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}




Method writeCOSVariableSet(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="VariableSet")
{
    #dim strElement as PXW.DEV.Element
    #dim atom as PXW.DEV.Atom

    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariableSet
    If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(variablename) Set cssclass=$$$classVariableParameterSet

    if $ISOBJECT(..Analyser),$d(..Analyser.VariablesTypesElement(+element)) {
        ; don't overwrite any previous warnings tool tip
        set atom=element.FirstAtom()
        if '$d(..Analyser.ElementWarnings(+atom)) {
            Do ..wrapAtomHTML(atom,"<span title=""Type is "_..Analyser.VariablesTypesElement(+element)_""" class="""_cssclass_""" varid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
        }
    } else {
        Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" varid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    }

    If $ISOBJECT(..Analyser),$DATA(..Analyser.stringVarsElement(+element)) {
        Set value=..Analyser.stringVarsElement(+element)
        If value'="" {
            Set strElement=..Analyser.stringVarsElement(+element,"element")
            ; try and format it so its similar to the format in the source code
            Set formatted="",line=0
            For i=1:1:strElement.partsCount() {
                Set atom=strElement.partsGetAt(i)
                If atom.line>line {
                    If line>0 {
                        Set formatted=formatted_$CHAR(13)
                    }
                }
                Set line=atom.line ; always update the line, its possible to go backwards!
                Set formatted=formatted_atom.value
            }
            Do ..wrapElementHTML(element,"","<span title="""_$ZCONVERT(formatted,"O","HTML")_""" class='hiddencopy' onclick=""copyTextToClipboard('"_$ZCONVERT($ZCONVERT(formatted,"O","JS"),"O","HTML")_"');"">copy</span>")
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSMacrocall(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="Macrocall")
{
    #dim a as %Dictionary.ClassDefinition
    $$$DEBUGMethodBegin
    Set macroatom=element.partsGetAt(2)
    If $ISOBJECT(macroatom) {
        Set name=macroatom.ToString(0)
        If name'="" {
            If $ISOBJECT(..Analyser) {
                ;zw ..Analyser,name
                If '$DATA(..Analyser.DefinedMacros(name)) {
                    Do ..wrapAtomHTML(macroatom,"<a class="""_$$$classProgramLabel_""" href="""_..HREFToInclude(,element.ToString(0))_""">","</a>")
                } Else {
                    Do ..wrapAtomHTML(macroatom,"<span class="""_$$$classProgramLabel_""" title'Local macro'>","</span>")
                }
            } Else {
                Do ..wrapAtomHTML(macroatom,"<a class="""_$$$classProgramLabel_""" href="""_..HREFToInclude(,element.ToString(0))_""">","</a>")
            }
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSCosCodeBlock(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CosCodeBlock")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='EmbeddedCOS'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSCosCodeBlockCurly(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CosCodeBlockCurly")
{
    $$$DEBUGMethodBegin
    s first=element.FirstAtom()
    s last=element.LastAtom()
    if first,first.value="{",last,last.value="}" {
        ; should be enough to make it unique without resorting to counting
        s varname="CodeBlockCurly"_(+element)_(+first)_(+last)
        Do ..wrapAtomHTML(first,"<span varid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
        Do ..wrapAtomHTML(last,"<span varid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSCosDirective(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CosDirective")
{
    $$$DEBUGMethodBegin
    ;#define
    Set keywordatom=element.FirstAtom()
    Set defineE=element.findFirstElementByType("CosDirectiveDefine",0)
    If '$ISOBJECT(defineE) {
        Set defineE=element.findFirstElementByType("CosDirectiveDefonearg",0)
    }
    If $ISOBJECT(defineE) {
        If ..ThisType="INC" {
            Set nameE=defineE.findFirstElementByType("CosDirectiveDefineName",0)
            If $ISOBJECT(nameE) {
                Set name=nameE.ToString(0)
                ;Set count=##class(PXW.Xref.Queries).GetCount(%NS,"INC",..This,name)
                Set count=..GetXrefCount(name,"")
                Set anchor="anchor"_name_nameE.type
                ;Set ..ThisMethod=name
                If ..BookMark'="",$$$UPPER(name)=$$$UPPER(..BookMark) {
                    ;d ..wrapElementHTML(element,"<a name='bookmark'>","</a>")
                    Set anchor="bookmark" ;
                    Do ..wrapElementHTML(nameE,"<span class="""_$$$classHilite_""">","</span>")
                } Else {
                    Do ..wrapElementHTML(nameE,"<span class="""_$$$classProgramLabel_""">","</span>")
                }
                Do ..AddToIndex(name,"MAC",anchor)
                Do ..wrapElementHTML(element,"<a name="""_anchor_""">","</a>") ; anchor goes before the member (ie before the comment)

                Set menu="<div class="""_$$$classLensMenu_"  nocopy"">"
                Set menu=menu_"<a class="""_$$$classLensOption_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("INC",..This,name)_""">Xref ("_count_") </a>"
                Set menu=menu_"</div>"
                Do ..wrapAtomHTML(keywordatom,menu,"")
            }
        } Else {
            Set nameE=defineE.findFirstElementByType("CosDirectiveDefineName",0)
            If $ISOBJECT(nameE) {
                Do ..wrapElementHTML(nameE,"<span class="""_$$$classProgramLabel_""">","</span>")
            }
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSCosCommandListContinue(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CommandListEolContinue")
{
    $$$DEBUGMethodBegin
    ; make the commands stand out like SQL
    Do ..wrapElementHTML(element,"<span class='EmbeddedSQL'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSClassExpression(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassExpression")
{
    $$$DEBUGMethodBegin
    ; ##class()
    Set classnameele=element.findFirstElementByType("ClassReference",0)
    Set classname=classnameele.ToString(0)
    Do ..FollowObjectChainForType(element,classname)
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSSuperExpression(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="SuperExpression")
{
    $$$DEBUGMethodBegin
    ; ##super()
    Set superA=element.FirstAtom()
    If $ISOBJECT(superA) {
        Set cls=..ClassServer.GetMethodOverrides(..This_"||"_..ThisMethod)
        Do ..wrapAtomHTML(superA,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(cls,..ThisMethod)_""">","</a>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}


Method writeCOSSpecialSystem(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="SpecialSystem")
{
    #dim chainE as PXW.DEV.Element
    #dim atom as PXW.DEV.Atom
    $$$DEBUGMethodBegin  
    Set classname="%SYSTEM"
    Set key="",firstAtomOfClass="",lastAtomOfClass="",chainE=""
    For  {
        Set atom=element.partsGetNext(.key)
        Quit:key=""
        If $PIECE(atom.type,":",1)="ObjectMemberIdentifier" {
            Set:firstAtomOfClass="" firstAtomOfClass=atom
            Set lastAtomOfClass=atom
            Set classname=classname_"."_atom.value
        } ElseIf atom.type="ObjectChain" {
            Set chainE=atom
        }
    }
    If $ISOBJECT(firstAtomOfClass),$ISOBJECT(lastAtomOfClass) {
        Do ..wrapAtomHTML(firstAtomOfClass,"<a class="""_$$$classProgramName_""" href="""_..HREFToClass(classname)_""">","")
        Do ..wrapAtomHTML(lastAtomOfClass,"","</a>")
    }
    Do:$ISOBJECT(chainE) ..FollowObjectChainForType(chainE,classname)
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSThisThing(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="ThisObject,ThisObjectDirectProperty,ThisObjectSet,ThisObjectDirectPropertySet")
{
    $$$DEBUGMethodBegin
    If ..This'="" {
        Set classname=..This
        If classname'="" Do ..FollowObjectChainForType(element,classname)
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSLabelDefinition(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="LabelDefinition")
{
    #dim labatom,anchorAtom as PXW.DEV.Atom

    $$$DEBUGMethodBegin
    Set labatom=element.FirstAtom()
    Set lab=labatom.value
    Set ..ThisLabel=lab
    Set anchorAtom=labatom.getComment()
    If anchorAtom="" Set anchorAtom=labatom
    If lab=..HiliteLabel {
        If anchorAtom=labatom {
            Do ..wrapAtomHTML(anchorAtom,"<a name='Bookmark' class="""_$$$classHilite_""">","</a>")
        } Else {
            Do ..wrapAtomHTML(anchorAtom,"<a name='Bookmark'>","</a>")
            Do ..wrapAtomHTML(labatom,"<a class="""_$$$classHilite_""">","</a>")
        }
        If ..HilitePlus'="" Set ..HiLiteLine=labatom.line+..HilitePlus
    } Else {
        Set labname=..ThisMethod_lab
        Set anchor=$TRANSLATE("LAB"_labname,"$^%_","")
        Do ..wrapAtomHTML(labatom,"<span class="""_$$$classLabelDef_""" id="""_anchor_"SPAN"" >","</span>") ; not sure why the ID needs SPAN on the end...
        Do ..wrapAtomHTML(anchorAtom,"<a name="""_anchor_""" >","</a>") 
        Do ..AddToIndex(labname,"Label",anchor)
        /*
        */
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSLabelReference(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="LabelReference")
{
    $$$DEBUGMethodBegin
    Set lab=element.ToString(0)
    If lab["^" {
        Do ..wrapElementHTML(element,"<a class="""_$$$classLabel_""" href="""_..HREFToRoutine(lab)_""">","</a>")
    } Else {
        Set labname=$TRANSLATE("LAB"_..ThisMethod_lab,"$^%_","")
        Do ..wrapElementHTML(element,"<a class="""_$$$classLabel_""" href=""#"_labname_""">","</a>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSPythonImport(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="PythonImport")
{
    $$$DEBUGMethodBegin
    Set stringE=element.findFirstElementByType("String")
    If $ISOBJECT(stringE) {
        Set atom=stringE.FirstAtom()
        If $ISOBJECT(atom) {
            Do ..wrapAtomHTML(atom,"<a class="_$$$classProgramName_" href="""_..HREFToPython(atom.value)_""">","</a>")
            Set atom.type="pythonimport"
        }
    }       
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSCosDirectiveIncludeName(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CosDirectiveIncludeName")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<a class="""_$$$classProgramName_""" href="""_..HREFToInclude(element.ToString(0))_""">","</a>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSClassmethodMethod(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassmethodMethod")
{
    $$$DEBUGMethodBegin
    If $ISOBJECT(..Analyser) {
        Set expressionE=element.findFirstElementByType("Expression")
        If $ISOBJECT(expressionE) {
            Set simple=..Analyser.SimplifyExpression(expressionE) 
            ; its a string, so its a hard coded method name
            If $EXTRACT(simple,1)="""",$EXTRACT(simple,*)="""" {
                Set mname=$TRANSLATE(simple,"""","")
                Do ..wrapElementHTML(expressionE,"<a href="""_##class(PXW.Tools.DEV.Xref).HREFTo("CLS","*",mname)_""">","</a>")
            }
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSClassReference(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassReference,ClassName")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<a class="_$$$classProgramName_" href="""_..HREFToClass(element.ToString(0))_""">","</a>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSGlobals(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="GlobalRef,GlobalRefSet")
{
    $$$DEBUGMethodBegin
    Set setting=0
    If element.type="GlobalRefSet" Set setting=1
    Set fullrefE=element.findFirstElementByType("GlobalRefFull",0)
    If fullrefE="" Set fullrefE=element.findFirstElementByType("GlobalRefSpecial",0)
    If $ISOBJECT(fullrefE) {
        ; On a global clicking on the ^ will take directly to the XREF since we don't
        ; have any other details about the global at the moment.
        ; Clicking on the name of the global highlights it like a regular variable
        Set globalElement=fullrefE.findFirstElementByType("GlobalName",0)
        Set upa=fullrefE.FirstAtom() ; ^ is always at the start
        Set namea=globalElement ;.ToStringAtomsOnly() 
        Set subsE=fullrefE.findFirstElementByType("SubscriptParameterList",0),subs=""
        If $ISOBJECT(subsE),$ISOBJECT(..Analyser) Set subs=..Analyser.SimplifySubscripts(subsE)
        If $ISOBJECT(namea) {
            Do ..wrapAtomHTML(upa,"<a class="""_$$$classGlobalSet_""" href="""_##class(PXW.Tools.DEV.Xref).HREFTo("GBL",namea.ToStringAtomsOnly(0),subs)_""">","</a>")
            Set varname="GLOBAL"_namea.ToStringAtomsOnly(0)
            If setting {
                Do ..wrapAtomHTML(namea,"<span class="""_$$$classGlobalSet_""" varid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
                    } Else {
                Do ..wrapAtomHTML(namea,"<span class="""_$$$classGlobal_""" fetchid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
            }
        }
    } Else {
        ; not sure what we can do with naked refs here (other than make them stand out as a bad thing)
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSHtmlBody(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="HtmlBody")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='EmbeddedXML'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSJsBody(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="JsBody")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='EmbeddedJS'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSSqlBody(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="SqlBody")
{
    $$$DEBUGMethodBegin
    If ..FormatEmbeddedSQl {
        Set formatter=##class(PXW.DEV.BNF.Format.SQL).%New()
        Do formatter.formatElement(element,"STARTSQL")
    }
    Set ..SqlProgramAnalyser=""
    Do ..wrapElementHTML(element,"<span class='EmbeddedSQL'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeCOSObjectVariable(element As PXW.DEV.BNF.Elements.COS) As PXW.DEV.BNF.Compilers.elementHandler(Type="ObjectVariable")
{
    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariable
    If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(variablename) Set cssclass=$$$classVariableParameter
    Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" fetchid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeJSCosMethodReference(element As PXW.DEV.BNF.Elements.JS) As PXW.DEV.BNF.Compilers.elementHandler(Type="CosMethodReference")
{
    $$$DEBUGMethodBegin
    Set method=element.ToString(0)
    ; method in ..this class
    If method?1".."1.E {
        Do ..wrapElementHTML(element,"<a class="_$$$classProgramLabel_" href="""_..HREFToClass(..This,$PIECE(method,"..",2))_""">","</a>")
    } Else {
        Do ..wrapElementHTML(element,"<a class="_$$$classProgramLabel_" href="""_..HREFToClass($PIECE(method,".",1,*-1),$PIECE(method,".",*))_""">","</a>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeJSIdentifier(element As PXW.DEV.BNF.Elements.JS) As PXW.DEV.BNF.Compilers.elementHandler(Type="Identifier")
{
    $$$DEBUGMethodBegin
    Set variablename=element.ToStringAtomsOnly(0)
    ; add the hiliting function to the first atom only
    Set atom=element.FirstAtom()
    Set cssclass=$$$classVariable
    If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(variablename) Set cssclass=$$$classVariableParameter
    Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" fetchid="""_variablename_""" onclick=""HiliteSets('"_variablename_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

/*method writeCOS(element As PXW.DEV.BNF.Elements.COS) AS PXW.DEV.BNF.Compilers.elementHandler(Type="")
{
    q ""
}
*/
Method writeSQLStoredFunction(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="SqlStoredFunction")
{
    $$$DEBUGMethodBegin
    Set spnameA=element.FirstAtom()
    If $ISOBJECT(spnameA),..This'="",$ISOBJECT(..ClassServer) {
        Set schema=..ClassServer.GetClassSchemaName(..This)
        If schema'="" {
            Do ..wrapElementHTML(spnameA,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(schema_"."_spnameA.ToString(0))_""">","</a>") 
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLStoredProcName(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="StoredProcName")
{
    $$$DEBUGMethodBegin
    Set spname=element.ToString(0)
    Do ..wrapElementHTML(element,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(spname)_""">","</a>") 
    $$$DEBUGMethodEnd
    Quit ""
}

/// WHY IS THIS HERE and not just in a WithClause section?
Method writeSQLWithCommand(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="WithCommand")
{
    $$$DEBUGMethodBegin
    Do element.findElementsByType("WithClause",.withlist)
    For i=1:1:withlist.Count() {
        Set withE=withlist.GetAt(i)
        Set aliasE=withE.findFirstElementByType("AliasName")	    
        If $ISOBJECT(aliasE) {
            Set aliasname="alias"_aliasE.ToString(0)
            Set atom=aliasE.FirstAtom()
            Do ..wrapAtomHTML(atom,"<span class='SQLTableAliasSet' title='show alias usage' varid="""_$$$UPPER(aliasname)_""" onclick=""HiliteSets('"_$$$UPPER(aliasname)_"');"">","</span>")
            Do ..wrapAtomHTML(withE,"<span defid="""_$$$UPPER(aliasname)_""">","</span>")
        }	    
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

/*
Method writeSQLWithClause(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="WithClause")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='SQLSection'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}
*/

Method writeSQLWhereClause(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="WhereClause")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='SQLSection'>","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLDerivedColumn(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="DerivedColumn")
{
    #define colname(%cn) $TR($$$UPPER(%cn),$c(34),"")
    ; work out what this column is called
    ; either from the AS clause or if its just referencing 
    ; a single column, that column is the name
    ; then create an ID for it so it can be highlighted
    #dim col as PXW.DEV.Element
    $$$DEBUGMethodBegin
    Set col=element
    Set classtxt="class='SQLSection'"
    Set colname="colxxxx"

    Set asclause=col.findFirstElementByType("AsClause",0)
    If $ISOBJECT(asclause) {
        Set colnameE=asclause.findFirstElementByType("ColumnName",0)
        If $ISOBJECT(colnameE) {
            Set colname="col"_$$$UPPER(colnameE.ToString(0))
            Do ..wrapElementHTML(colnameE,"<span varid="""_$$$colname(colname)_""" onclick=""HiliteSets('"_$$$colname(colname)_"');"">","</span>")
        }
    } Else {
        Kill colrefs
        ; if the column is just a reference to another column
        Do col.findElementsByType("ColumnReference",.colrefs,2)
        If $ISOBJECT($GET(colrefs)),colrefs.Count()=1 {
            Set colnameE=colrefs.GetAt(1).findFirstElementByType("ColumnName",0)
            If $ISOBJECT(colnameE) {
                Set colname="col"_$$$UPPER(colnameE.ToString(0))
            }
        }
    }
    If ..BookMark'="",$$$colname(colname)=$$$colname("col"_..BookMark) {
        Set classtxt="class="""_$$$classHilite_""""
    }
    Do ..wrapElementHTML(col,"<span "_classtxt_" defid="""_$$$colname(colname)_""">","</span>")        
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLJoin(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="Join")
{
    $$$DEBUGMethodBegin
    ; find the alias name of the entire join
    Do ..findElementsSkipSub(element,"AliasName",.list)
    If $ISOBJECT(list) {
        Set aliasname="alias"_list.GetAt(1).ToString(0)
        Do ..wrapElementHTML(element,"<span  defid="""_$$$UPPER(aliasname)_""" class='SQLSection'>","</span>")    
    } Else {
        Do ..wrapElementHTML(element,"<span class='SQLSection'>","</span>")
    }
    $$$DEBUGMethodEnd
    Quit ""
}

ClassMethod findElementsSkipSub(Object As PXW.DEV.Element, Type As %String, ByRef OutputList As %ListOfObjects(ELEMENTTYPE = "PXW.DEV.Element")="")
{
    #dim ele as PXW.DEV.Element
    If Object.type=Type {
        If '$ISOBJECT($GET(OutputList)) { 
            Set OutputList=##class(%Library.ListOfObjects).%New()
        }
        Do OutputList.Insert(Object)				
    }
	For i=1:1:Object.partsCount() {
		Set ele=Object.partsGetAt(i)
		If ele.IsElement {
            If ele.type="SelectCommand" || ele.type="WithCommand" {
				; do nothing for select
			} Else {
				Do ..findElementsSkipSub(ele,Type,.OutputList)
			}
		}
	}
}


Method writeSQLProgram(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="QuerySpecification")
{
    #dim sqlanalyse as PXW.DEV.BNF.Analyse.SQL
    $$$DEBUGMethodBegin
    If ..SqlProgramAnalyser="" {
        Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"SQL")
        Set sqlanalyse.ClassServer=..ClassServer
        Set sqlanalyse.This=..This
        Set sqlanalyse.SqlProgram=1
        Do sqlanalyse.checkElement(element)
        Set ..SqlProgramAnalyser=sqlanalyse
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLSelectCommand(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="SelectCommand")
{
    #dim sqlanalyse as PXW.DEV.BNF.Analyse.SQL
    #define colname(%cn) $TR($$$UPPER(%cn),$c(34),"")

    $$$DEBUGMethodBegin
    If $ISOBJECT(..SqlProgramAnalyser) {
        Set sqlanalyse=$GET(..SqlProgramAnalyser.SelectCommandAnalysis(+element))
    } Else {
        Set sqlanalyse=""
    }
    If sqlanalyse="" {
        ; certain types of subquery are not being covered by the program analyse yet, so treat separately for now
        Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"SQL")
        Set sqlanalyse.ClassServer=..ClassServer
        Set sqlanalyse.This=..This
        Do sqlanalyse.checkElement(element)
    }
    Set cref=""
    While sqlanalyse.NextColumnReference(.cref,.fulltable,.fieldname) {
        Set aliasNameE=cref.findFirstElementByType("AliasName",1) ; hmm, in a group, can we promote in bnf?
        Set columnNameE=cref.findFirstElementByType("ColumnName",0)
        If $ISOBJECT(..SqlProgramAnalyser) {
            If fulltable'="",$DATA(..SqlProgramAnalyser.withReferences(fulltable)) {
                Set fulltable=""
            }
        }
        If fulltable'="" {
            Do ..FollowImplicitJoins(cref,fulltable)
        } Else {
            Set colname="col"_$$$UPPER(fieldname)
            If fulltable'="" {
                Do ..FollowImplicitJoins(cref,fulltable)
            } Else {
                Do ..wrapElementHTML(columnNameE,"<span class="""_$$$classObjectMember_""" title='still unable to determine class, possibly because of subquery' fetchid="""_$$$colname(colname)_""" onclick=""HiliteSets('"_$$$colname(colname)_"');"">","</span>")
            }
        }
        If $ISOBJECT(aliasNameE) {
            Set aliasname="alias"_aliasNameE.ToString(0)
            Set atom=aliasNameE.FirstAtom()
            Do ..wrapAtomHTML(atom,"<span class='SQLTableAlias' title='show alias usage' fetchid="""_$$$UPPER(aliasname)_""" onclick=""HiliteSets('"_$$$UPPER(aliasname)_"');"">","</span>")
        }
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLInsertCommand(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="InsertCommand")
{
    ;Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.SQL).%New(..ClassServer)
    #dim sqlanalyse as PXW.DEV.BNF.Analyse.SQL
    $$$DEBUGMethodBegin
    Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"SQL")
    Set sqlanalyse.ClassServer=..ClassServer
    Set sqlanalyse.This=..This
    Do sqlanalyse.checkElement(element)
    Set columnNameE=""
    While sqlanalyse.NextColumnReference(.columnNameE,.fulltable,.fieldname,.colnum) {
        If fulltable'="" {
            Do ..wrapElementHTML(columnNameE,"<a title=""Col "_colnum_""" class="""_$$$classObjectMember_""" href="""_..HREFToSQLTable(fulltable,columnNameE.ToString(0))_""">","</a>")
            Set colidx(colnum)=columnNameE.ToString(0)
        } Else {
            ; should always be a name
        }
    }  
    ; only one of these xpath searches will find anything
    ; if they do find something it attempts to map to the columns above
    Kill values
    Do element.findElementsXPath("InsertMethod/InsertValuesList/UpdateValues/SqlExpression",.values)
    Do element.findElementsXPath("InsertMethod/InsertMultirow/SelectCommand/SelectList/SelectSublist/DerivedColumn/SqlExpression",.values)
    If $ISOBJECT($Get(values)) {
        For i=1:1:values.Count() {
            Set valueE=values.GetAt(i)
            Do ..wrapElementHTML(valueE,"<span class=""SQLSection"" title=""Col "_i_" ("_$GET(colidx(i))_")"">","</span>")
            ;do ..wrapElementHTML(valueE,"<span class="""_$$$classLensOption_""">"_$g(colidx(i))_"=</span><span class=""SQLSection"" title=""Col "_i_" ("_$g(colidx(i))_")"">","</span>")
        }
    }
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLUpdateCommand(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="UpdateCommand")
{
    ;Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.SQL).%New(..ClassServer)
    #dim sqlanalyse as PXW.DEV.BNF.Analyse.SQL
    $$$DEBUGMethodBegin
    Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"SQL")
    Set sqlanalyse.ClassServer=..ClassServer
    Set sqlanalyse.This=..This
    Do sqlanalyse.checkElement(element)
    Set columnNameE=""
    While sqlanalyse.NextColumnReference(.columnNameE,.fulltable,.fieldname) {
        If fulltable'="" {
            Do ..wrapElementHTML(columnNameE,"<a class="""_$$$classObjectMember_""" href="""_..HREFToSQLTable(fulltable,columnNameE.ToString(0))_""">","</a>")            
        } Else {
            ; should always be a name
        }
    }    
    $$$DEBUGMethodEnd
    Quit ""
}


Method writeSQL(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="")
{
    ;Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.SQL).%New(..ClassServer)
    #dim sqlanalyse as PXW.DEV.BNF.Analyse.SQL
    $$$DEBUGMethodBegin
    Set sqlanalyse=##class(PXW.DEV.BNF.Analyse.analyser).NewForLanguage(..ThisType,"SQL")
    Set sqlanalyse.ClassServer=..ClassServer
    Set sqlanalyse.This=..This
    Do sqlanalyse.checkElement(element)
    Set columnNameE=""
    While sqlanalyse.NextColumnReference(.columnNameE,.fulltable,.fieldname) {
        If fulltable'="" {
            Do ..wrapElementHTML(columnNameE,"<a class="""_$$$classObjectMember_""" href="""_..HREFToSQLTable(fulltable,columnNameE.ToString(0))_""">","</a>")            
        } Else {
            ; should always be a name
        }
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLDirectTable(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="DirectTable")
{
    $$$DEBUGMethodBegin
    Set direct=element
    If $ISOBJECT(direct) {
        Set tablenameE=direct.findFirstElementByType("TableName",0)
        If $ISOBJECT(tablenameE) {
            Set tablename=tablenameE.ToString(0)
            ; is it a reference to a WITH?
            If tablename'="", tablename'[".", $ISOBJECT(..SqlProgramAnalyser), $GET(..SqlProgramAnalyser.withReferences(tablename))'="" {
                Set aliasname="alias"_tablename
                Do ..wrapElementHTML(tablenameE,"<span class='SQLTableAlias' title='show alias usage' fetchid="""_$$$UPPER(aliasname)_""" onclick=""HiliteSets('"_$$$UPPER(aliasname)_"');"">","</span>")
            } Else {
                ; Carry through bookmark. 
                ; This is so that if there is something like 
                ;  SELECT X FROM VIEW 
                ; and the view says 
                ;  SELECT * FROM OTHERVIEW 
                ; we carry through that X is going to be the interesting thing in the OTHERVIEW
                Do ..wrapAtomHTML(tablenameE,"<a class="_$$$classProgramName_" href="""_..HREFToSQLTable(tablename,..BookMark)_""">","</a>")
            }
        }
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLTableAlias(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="TableAlias")
{
    $$$DEBUGMethodBegin
    $$$DEBUGMethodEnd
    Quit ""
}

Method writeSQLTableAsClause(element As PXW.DEV.BNF.Elements.SQL) As PXW.DEV.BNF.Compilers.elementHandler(Type="TableAsClause")
{
    $$$DEBUGMethodBegin
    Set aliasE=element.findFirstElementByType("AliasName")
    If $ISOBJECT(aliasE) {
        Set aliasname="alias"_aliasE.ToString(0)
        Set atom=aliasE.FirstAtom()
        Do ..wrapAtomHTML(atom,"<span class='SQLTableAliasSet' title='show alias usage' varid="""_$$$UPPER(aliasname)_""" onclick=""HiliteSets('"_$$$UPPER(aliasname)_"');"">","</span>")
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

/*
method writeSQL(element As PXW.DEV.BNF.Elements.SQL) AS PXW.DEV.BNF.Compilers.elementHandler(Type="")
{
    
    q ""
}
*/
Method writePYFile(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="File")
{
    $$$DEBUGMethodBegin
    Do ..wrapElementHTML(element,"<span class='EmbeddedPython'>","</span>") 
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYClassDefRaw(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="ClassDefRaw")
{
    #dim nameatom as PXW.DEV.Atom

    $$$DEBUGMethodBegin
    Set nameatom=element.partsGetAt(2) ; should be 2
    If $ISOBJECT(nameatom) {
        Set aname="pyClassName"_nameatom.value
        Do ..AddToIndex(nameatom.value,"Class",aname)
        Do ..wrapAtomHTML(nameatom,"<span id="""_aname_""" class="_$$$classProgramName_">","</span>")
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYFunctionDef(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="FunctionDef")
{
    $$$DEBUGMethodBegin
    Set ..PythonAnalyser=##class(PXW.DEV.BNF.Analyse.Python).%New()
    Set ..PythonAnalyser.This=..This
    Do ..PythonAnalyser.middle(element)

    Set nameatom=element.partsGetAt(2) ; should be 2
    If $ISOBJECT(nameatom) {
        Do ..wrapAtomHTML(nameatom,"<span class="_$$$classProgramLabel_">","</span>")
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYFunctionDefRaw(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="FunctionDefRaw")
{
    #dim nameatom as PXW.DEV.Atom
    $$$DEBUGMethodBegin
    Set nameatom=element.partsGetAt(2) ; should be 2
    If $ISOBJECT(nameatom) {
        Set aname="pyDefName"_nameatom.value
        Do ..AddToIndex(nameatom.value,"MethodName",aname)
        Do ..wrapAtomHTML(nameatom,"<span id="""_aname_""" class="_$$$classProgramLabel_">","</span>")
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYImportStmt(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="ImportStmt")
{
    $$$DEBUGMethodBegin
    Set nameE=element.findFirstElementByType("DottedName")
    If $ISOBJECT(nameE) {
        Set name=nameE.ToString(0)
        Do ..wrapElementHTML(nameE,"<a class="_$$$classProgramName_" href="""_..HREFToPython(name)_""">","</a>")
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYImportFrom(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="ImportFrom")
{
    $$$DEBUGMethodBegin
    Set nameE=element.findFirstElementByType("DottedAsNames")
    If $ISOBJECT(nameE) {
        Set name=nameE.ToString(0)
        Do ..wrapElementHTML(nameE,"<a class="_$$$classProgramName_" href="""_..HREFToPython(name)_""">","</a>")
    }   
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYStarTarget(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="StarTarget")
{
    $$$DEBUGMethodBegin
    Set varname=element.ToString(0)
    Set cssclass=$$$classVariable
    If $ISOBJECT(..PythonAnalyser),..PythonAnalyser.IsParameterVariable(varname) Set cssclass=$$$classVariableParameter
    Do ..wrapElementHTML(element,"<span class="""_cssclass_""" varid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYParam(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="Param")
{
    $$$DEBUGMethodBegin
    Set varname=element.ToString(0)
    Set cssclass=$$$classVariable
    If $ISOBJECT(..PythonAnalyser),..PythonAnalyser.IsParameterVariable(varname) Set cssclass=$$$classVariableParameter
    Do ..wrapElementHTML(element,"<span class="""_cssclass_""" varid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")  
    $$$DEBUGMethodEnd
    Quit ""
}

Method writePYAtom(element As PXW.DEV.BNF.Elements.Python) As PXW.DEV.BNF.Compilers.elementHandler(Type="Atom")
{
    #dim atom as PXW.DEV.Atom

    $$$DEBUGMethodBegin
    Set akey=""
    For  {
        Set atom=element.partsGetNext(.akey)
        Quit:akey=""

        If atom.IsAtom {
            Set type=$PIECE(atom.type,":",1)
            If type="Identifier" {
                Set varname=atom.value
                Set cssclass=$$$classVariable
                If $ISOBJECT(..Analyser),..Analyser.IsParameterVariable(varname) Set cssclass=$$$classVariableParameter
                If $ISOBJECT(..PythonAnalyser),..PythonAnalyser.IsParameterVariable(varname) Set cssclass=$$$classVariableParameter
                Do ..wrapAtomHTML(atom,"<span class="""_cssclass_""" fetchid="""_varname_""" onclick=""HiliteSets('"_varname_"');"">","</span>")
            } 
        }
    }    
    $$$DEBUGMethodEnd
    Quit ""
}

/*
method writePY(element As PXW.DEV.BNF.Elements.Python) AS PXW.DEV.BNF.Compilers.elementHandler(Type="")
{
    
    q ""
}
*/
Method FollowObjectChainForType(ParentElement As PXW.DEV.Element, StartClassName As %String)
{
    #dim atom as PXW.DEV.Atom

    $$$DEBUGMethodBegin
    If (ParentElement.type="ThisObject") || (ParentElement.type="ThisObjectSet") {
        Set this=ParentElement.findFirstElementByType("ThisObjectSelf",0) ; ..property
        If $ISOBJECT(this) {
            Set objectchain=this.findFirstElementByType("ObjectChainNoDot",0)
        } Else {
            Set this=ParentElement.findFirstElementByType("ThisObjectThis",0) ; $this.property
            If $ISOBJECT(this) {
                Set objectchain=this.findFirstElementByType("ObjectChain",0)
            } else {
                set objectchain=""
            }
        }
    } ElseIf (ParentElement.type="ThisObjectDirectProperty") || (ParentElement.type="ThisObjectDirectPropertySet") {
        Set objectchain=ParentElement.findFirstElementByType("ObjectChainItem",0) ; i%property
    } Else {
        Set objectchain=ParentElement.findFirstElementByType("ObjectChain",1) ; var.property
    }
    Set toclass=StartClassName
    Set path=""
    While $ISOBJECT(objectchain) {
        
        Set propertyatom="",akey=""
        ; the objectchain has the "." and the name
        For  {
            Set atom=objectchain.partsGetNext(.akey)
            Quit:akey=""

            If atom.IsAtom,atom.value'="." {
                Set propertyatom=atom
            }
        }
        ; If we have an analyser then use it's results otherwise work it out the old way:
        ; The old way is to build a "path" and put that into the href and work out the
        ; final class when the link is clicked.
        if $ISOBJECT(..Analyser) {
            Do ..wrapAtomHTML(propertyatom,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(toclass,propertyatom.value)_""">","</a>")
            Set toclass=$GET(..Analyser.VariablesTypesElement(+objectchain))
        } else {
            Do ..wrapAtomHTML(propertyatom,"<a class="""_$$$classObjectMember_""" href="""_..HREFToClass(toclass,path)_""">","</a>")
        }
        Set path=path_"."_propertyatom.value       
        Do ..writeCOSParameterChecks(StartClassName,path,objectchain)

        Set objectchain=objectchain.findFirstElementByType("ObjectChain",0) 
    }

    $$$DEBUGMethodEnd
}

Method writeCOSParameterChecks(ClassName As %String, MethodPath As %String, Element As PXW.DEV.Element)
{
    $$$DEBUGMethodBegin
   If ClassName="%SQL.Statement",MethodPath=".%PrepareClassQuery" {
        ;ClassName As %String = "", pQueryName As %String = "",
        Set paramsE=Element.findFirstElementByType("FunctionParameterList")
        Do paramsE.findElementsByType("FunctionParameter",.plist,0)
        If $ISOBJECT($GET(plist)) {
            Set class="",query=""
            Set p1=plist.GetAt(1),p2=plist.GetAt(2)
            ; ----- P1 (classname)
            Kill atoms
            ;Set flat1=..flattenlist(p1,.atoms)
            Do ..flattenlist(p1,.atoms)
            ;zw flat1,atoms
            ; "classname"
            ; flat1=$lb($lb("String","PXW.DEV.UnitTests.ClassToDisplay"))
            If atoms.Count()=1,$PIECE(atoms.GetAt(1).type,":",1)="String" {
                Set class=atoms.GetAt(1).value
            }
            ; ..%ClassName(1)
            ; flat1=$lb($lb("ObjectMemberIdentifier","%ClassName"),$lb("Number","1"))
            If atoms.Count()=2,$$$UPPER(atoms.GetAt(1).value)="%CLASSNAME" {
                Set class=..This
            }
            ; $classname()
            ; flat1=$lb($lb("keyword","classname"))
            If atoms.Count()=1,$$$UPPER(atoms.GetAt(1).value)="CLASSNAME" {
                Set class=..This
            }
 
            ; ----- P2 (query)
            If class'="" {
                Kill atoms
                ;Set flat2=..flattenlist(p2,.atoms)
                Do ..flattenlist(p2,.atoms)
                ; "classname"
                ; flat=$lb($lb("String","PXW.DEV.UnitTests.ClassToDisplay"))
                If atoms.Count()=1,$PIECE(atoms.GetAt(1).type,":",1)="String" {
                    Set query=atoms.GetAt(1).value
                    Set a=atoms.GetAt(1)
                    Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
                }
            }
        }
    }
    If ClassName="%Library.ResultSet",MethodPath=".%New" {
        Set paramsE=Element.findFirstElementByType("FunctionParameterList")
        Do paramsE.findElementsByType("FunctionParameter",.plist,0)
        If $ISOBJECT($GET(plist)) {
            Kill atoms
            Set p1=plist.GetAt(1)
            ;Set flat=..flattenlist(p1,.atoms)
            Do ..flattenlist(p1,.atoms)

            ; "%Studio.Project:ProjectList
            ; flat=$lb($lb("String","%Studio.Project:ProjectList"))
            If atoms.Count()=1,$PIECE(atoms.GetAt(1).type,":",1)="String" {
                Set val=atoms.GetAt(1).value
                Set class=$PIECE(val,":",1)
                Set query=$PIECE(val,":",2)
                Set a=atoms.GetAt(1)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }

            ; ..%ClassName(1)_":ProjectList"
            ;=flat=$lb($lb("ObjectChainNoDot","%ClassName"),$lb("Number","1"),$lb("String",":ProjectList"))
            If atoms.Count()=3,$$$UPPER(atoms.GetAt(1).value)="%CLASSNAME",$PIECE(atoms.GetAt(3).type,":",1)="String" {
                Set class=..This
                Set query=$PIECE(atoms.GetAt(3).value,":",2)
                Set a=atoms.GetAt(3)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }
            
            ; ..%ClassName(1)_":"_"ProjectList"
            ; flat=$lb($lb("ObjectChainNoDot","%ClassName"),$lb("Number","1"),$lb("String",":"),$lb("String","ProjectList"))
            If atoms.Count()=4,$$$UPPER(atoms.GetAt(1).value)="%CLASSNAME",atoms.GetAt(3).value=":",$PIECE(atoms.GetAt(4).type,":",1)="String" {
                Set class=..This
                Set query=atoms.GetAt(4).value
                Set a=atoms.GetAt(4)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")

            }
            
            ; $classname($this)_":ProjectList"
            ; flat=$lb($lb("keyword","classname"),$lb("keyword","$this"),$lb("String",":ProjectList"))
            If atoms.Count()=3,$$$UPPER(atoms.GetAt(1).value)="CLASSNAME",$PIECE(atoms.GetAt(3).type,":",1)="String" {
                Set class=..This
                Set query=$PIECE(atoms.GetAt(3).value,":",2)
                Set a=atoms.GetAt(3)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }
            
            ; $classname($this)_":"_"ProjectList"
            ; flat=$lb($lb("keyword","classname"),$lb("keyword","$this"),$lb("String",":"),$lb("String","ProjectList"))
            If atoms.Count()=4,$$$UPPER(atoms.GetAt(1).value)="CLASSNAME",atoms.GetAt(3).value=":",$PIECE(atoms.GetAt(4).type,":",1)="String" {
                Set class=..This
                Set query=atoms.GetAt(4).value
                Set a=atoms.GetAt(4)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }
            
            ; $classname()_":ProjectList"
            ; flat=$lb($lb("keyword","classname"),$lb("String",":ProjectList"))
            If atoms.Count()=2,$$$UPPER(atoms.GetAt(1).value)="CLASSNAME",$PIECE(atoms.GetAt(2).type,":",1)="String" {
                Set class=..This
                Set query=$PIECE(atoms.GetAt(2).value,":",2)
                Set a=atoms.GetAt(2)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }

            ; $classname()_":"_"ProjectList"
            ; flat=$lb($lb("keyword","classname"),$lb("String",":"),$lb("String","ProjectList"))
            If atoms.Count()=3,$$$UPPER(atoms.GetAt(1).value)="CLASSNAME",atoms.GetAt(2).value=":",$PIECE(atoms.GetAt(3).type,":",1)="String" {
                Set class=..This
                Set query=atoms.GetAt(3).value
                Set a=atoms.GetAt(3)
                Do ..wrapAtomHTML(a,"<a class="_$$$classProgramName_" href="""_..HREFToClass(class,query)_""">","</a>")
            }

        }
    }
    $$$DEBUGMethodEnd
}

ClassMethod flattenlist(Element As PXW.DEV.Element, AtomList As %Library.ListOfObjects(ELEMENTTYPE = "PXW.DEV.Atom")) As %List
{
	#dim a as PXW.DEV.Atom
	#dim e as PXW.DEV.Element
	
    $$$DEBUGMethodBegin
    If '$ISOBJECT($GET(AtomList)) Set AtomList=##class(%Library.ListOfObjects).%New()
    
 	Set akey=""
	Set list=""
    If Element.partsCount()=1 {
        Set single=1
    } Else {
        Set single=0
    }
	If 'single {
        ;Set list=list_$lb(Element.type)
    }
	For  {
		Set a=Element.partsGetNext(.akey)
		Quit:akey=""

        If a.IsElement {
            Set list=list_..flattenlist(a,.AtomList)
        } ElseIf $PIECE(a.type,":",1)="punctuation" {
            ; forget punctuation for the timebeing
            ;Set list=list_$lb($lb("punctuation",a.value))
            ;do AtomList.Insert(a)
            
            ; Unless the thing truely IS punctuation. Due to complexity deep in the parser $this counts as punctuation, which is wrong.
            If a.value'?1.P {
                Set list=list_$LISTBUILD($LISTBUILD("keyword",a.value))
                Do AtomList.Insert(a)
            }

        } Else {
            Set list=list_$LISTBUILD($LISTBUILD($PIECE(a.type,":",1),a.value))
            Do AtomList.Insert(a)
        }		
	}
	If 'single {
        ;Set str=str_"}"
    }
    $$$DEBUGMethodEnd
	Quit list
}

Method FollowImplicitJoins(ColumnReference As PXW.DEV.Element, fulltable As %String)
{
    #dim crefimpE as PXW.DEV.Element

    ; SELECT Race->Circuit->Location 
    ;Element=ColumnReference PXW.DEV.BNF.Element @121511
    ;.Element=ColumnName PXW.DEV.BNF.Element @121378
    ;..type=ColumnName:
    ;.. Race
    ;.Element=ColumnReferenceImplicit PXW.DEV.BNF.Element @121631
    ;..Element=ColumnReferenceImplicitRep8 PXW.DEV.BNF.Element @121505
    ;...type=punctuation:
    ;... ->
    ;...Element=ColumnName PXW.DEV.BNF.Element @120864
    ;....type=ColumnName:
    ;.... Circuit
    ;...type=punctuation:
    ;... ->
    ;...Element=ColumnName PXW.DEV.BNF.Element @121266
    ;....type=ColumnName:
    ;.... Location
    
    ;Set aliasNameE=ColumnReference.findFirstElementByType("AliasName",1) ; hmm, in a group, can we promote in bnf?
    $$$DEBUGMethodBegin
    Set columnNameE=ColumnReference.findFirstElementByType("ColumnName",0)
    Set crefimpE=ColumnReference.findFirstElementByType("ColumnReferenceImplicit",0)
    Do ..wrapElementHTML(columnNameE,"<a title="""_fulltable_""" class="""_$$$classObjectMember_""" href="""_..HREFToSQLTable(fulltable,columnNameE.ToString(0))_""">","</a>")
    If $ISOBJECT(crefimpE) {
        Set fulref=columnNameE.ToString(0)_"->"
        Set cols=##class(%ListOfObjects).%New()
        Do crefimpE.findElementsByType("ColumnName",.cols,2)
        For i=1:1:cols.Count() {
            Set ij=cols.GetAt(i)
            Set fulref=fulref_ij.ToString(0)
            Do ..wrapElementHTML(ij,"<a title="""_fulltable_""" class="""_$$$classObjectMember_""" href="""_..HREFToSQLTable(fulltable,fulref)_""">","</a>")
            Set fulref=fulref_"->"
        }
    }
    $$$DEBUGMethodEnd
}

/*
/// Here is line 1 of the description
/// Here is line 2 
/// below is a comment block that is not related 
Method wrapCommentBlock(Element As PXW.DEV.Element, preValue As %String = "", postValue As %String = "", subAtom As PXW.DEV.Atom)
{
    $$$DEBUGMethodBegin
    Set isFirstCall=0
    ; atom is what is being wrapped
    ; subatom is what we are currently processing
    ;i '$d(subAtom) { s subAtom=Element.partsGetAt(1),isFirstCall=1 }
    If '$DATA(subAtom) { Set subAtom=Element.FirstAtom(),isFirstCall=1 }
    If 
    ; this is going it do a load of inserts of the comment block as PRE the first atom
    Do ..wrapElementHTML(Element,preValue,"")
	If $ISOBJECT(subAtom.whitespace) {
		Do ..wrapCommentBlock(Element,,,subAtom.whitespace)
        ; clear the whitespace as we are don't want it out again
        Set subAtom.whitespace=""
	}
	If $ISOBJECT(subAtom.comment) {
		Do ..wrapCommentBlock(Element,,,subAtom.comment)
        ; clear the comment as we are don't want it out again
        Set subAtom.comment=""
	}
	

    ; don't forget ALL of this is PRE the atom, including the post value!
    Do ..wrapAtomHTML(Element,postValue,"")
    $$$DEBUGMethodEnd
}
*/
Method HREFToClass(Class As %String, Method As %String = "", PropertyParameter As %String = "") As %String
{
    Quit ##class(PXW.Tools.DEV.Class).HREFTo(Class,Method,,%NS,..This,PropertyParameter)
}

Method HREFToInclude(Include As %String = "", MacroName As %String = "") As %String
{
    Quit ##class(PXW.Tools.DEV.Include).HREFTo(Include,..This,MacroName) ; ,Method,,%NS,..This)
}

Method HREFToPython(Module As %String) As %String
{
    Quit ##class(PXW.Tools.DEV.PythonModule).HREFTo(Module)
}

Method HREFToRoutine(LabelRef As %String) As %String
{
    Quit ##class(PXW.Tools.DEV.Routine).HREFTo(LabelRef)
}

Method HREFToSQLTable(Name As %String, Field As %String = "") As %String
{
    Quit ##class(PXW.Tools.DEV.Class).HREFTo(Name,Field,,%NS,..This)
}

}
