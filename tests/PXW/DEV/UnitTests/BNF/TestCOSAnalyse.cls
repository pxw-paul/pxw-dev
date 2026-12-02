include PXW.Debuggers.Macros

Class PXW.DEV.UnitTests.BNF.TestCOSAnalyse Extends %UnitTest.TestCase
{

Method TestByrefTypeDerive()
{

    ; all parameters
    Set code=" Set ct=##class(PXW.DEV.Dictionary.CodeType).%OpenId(CodeType,cc,.sc)"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.VariablesTypes("ct")),"PXW.DEV.Dictionary.CodeType")
    do $$$AssertEquals($G(analyse.VariablesTypes("sc")),"%Library.Status")
   
    ; missing parameter
    Set code=" Set ct=##class(PXW.DEV.Dictionary.CodeType).%OpenId(CodeType,,.sc)"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.VariablesTypes("ct")),"PXW.DEV.Dictionary.CodeType")
    do $$$AssertEquals($G(analyse.VariablesTypes("sc")),"%Library.Status")

    ; dynamic
    Set code=" #dim obj as %Library.DynamicObject"_$c(13)
    set code=code_" set v=obj.thing1.subthing"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.VariablesTypes("v")),"%Library.DynamicObject") ; sub things of dynamic are dynamic

}

Method TestVariableStrings()
{
    #dim element as PXW.DEV.Element
    Set code=" set str1=""a string"""
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.stringVars("str1")),"a string")

    Set code=" set str2=""a string""_undefvar_"" end"""
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.stringVars("str2")),"a string end")

    Set code=" set def=""BBB"",str3=""a string""_def_"" end"""
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.stringVars("def")),"BBB")
    do $$$AssertEquals($G(analyse.stringVars("str3")),"a stringBBB end")


    Set code=" set str4=""a string"""_$c(13)
    set code=code_" set str4=str4_"" new line"""
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.stringVars("str4")),"a string new line")
    set element=analyse.stringVars("str4","element") 
    do $$$AssertEquals(element.partsCount(),2)
    do $$$AssertEquals(element.partsGetAt(1).line,1) ; these lines are the line numbers from the source code
    do $$$AssertEquals(element.partsGetAt(2).line,2)
}

/*Method TestVariableStrings5()
{
    #dim element as PXW.DEV.Element
    ; treat array of strings as a single string
    ; THIS IS NOT SUPPORTED AT THE MOMENT, its doing my head in, see checkCosSetItem

    Set code=" set str5(1)=""a string"""_$c(13)
    set code=code_" set str5(2)="" new line"""
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals($G(analyse.stringVars("str5")),"a string new line")
    set element=analyse.stringVars("str5","element") 
    do $$$AssertEquals(element.partsCount(),2)
    do $$$AssertEquals(element.partsGetAt(1).line,1) ; these lines are the line numbers from the source code
    do $$$AssertEquals(element.partsGetAt(2).line,2)
}
*/

Method TestVariableDefined()
{
    Set code=" set x1=1"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertTrue($D(analyse.VariablesSet("x1")))
    do $$$AssertTrue('$D(analyse.VariablesUsed("x1")))

    ;
    Set code=" set x2=y2"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertTrue($D(analyse.VariablesSet("x2")))
    do $$$AssertTrue('$D(analyse.VariablesUsed("x2")))
    do $$$AssertTrue('$D(analyse.VariablesSet("y2")))
    do $$$AssertTrue($D(analyse.VariablesUsed("y2")))
    
    ;
    Set code=" d label(x3)"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertTrue('$D(analyse.VariablesSet("x3")))
    do $$$AssertTrue($D(analyse.VariablesUsed("x3")))

    ;
    Set code=" d label(.x4)"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    ;do $$$AssertTrue($D(analyse.VariablesSet("x4"))) COME BACK TO THIS
    do $$$AssertTrue($D(analyse.VariablesUsed("x4")))
}

Method TestVariablesAtDepth() 
{
    ; The top level is depth 1, the first if is depth 2
    ; In this type of test you cannot check the lower level AFTER the if is complete
    ; because the end of if tidies everything up.

    ; x is defined at the end, y might not be
    Set code=" set x=1 if x=1 { set y=1 } write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)

    ; x is defined at the end, y might not be
    Set code=" set x=1 if x=1 { set z=1 } else { set y=1 } write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)
    
    ; x is defined at the end so is y
    Set code=" set x=1 if x=1 { set y=1 } else { set y=2 }  write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),1)
    
    ; x is defined at the end, y might not be 
    Set code=" set x=1 if x=1 { set y=1 } elseif x=2 { set y=2 } write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)

    ; x is defined at the end, y also is because it is set in the if, elseif and else
    Set code=" set x=1 if x=1 { set y=1 } elseif x=2 { set y=2 } else { set y=3 } write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),1)
}

Method TestVariablesAtDepth2() 
{
    ; x is defined at the end, y might not be because it is set in the if and else 
    ; but the elseif has a condition and that might not set y
    Set code=" set x=1,z=1 "
    set code=code_" if x=1 { set y=1 } "
    set code=code_" elseif x=2 { "
    set code=code_"   if z=1 { set y=2 } "
    set code=code_"   elseif z=2 { set y=3 } "
    set code=code_"   else { set y=4 } "
    set code=code_" } else { set y=3 } "
    set code=code_" write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),1)

   ; x is defined at the end, y might not be because it is set in the if and else but not elseif
    Set code=" set x=1 "
    set code=code_" if x=1 { set y=1 } "
    set code=code_" elseif x=2 { set noty=2 } "
    set code=code_" else { set y=3 } "
    set code=code_" write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)


    ; x is defined at the end, y might not be because it is set in the if and else 
    ; but the elseif has a condition and that might not set y
    Set code=" set x=1,z=1 "
    set code=code_" if x=1 { set y=1 } "
    set code=code_" elseif x=2 { "
    set code=code_"   if z=1 { set y=2 } "
    set code=code_" } else { set y=3 } "
    set code=code_" write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)

    ; x is defined at the end, y might not be because it is set in the if and else 
    ; but the elseif has a condition and that might not set y
    Set code=" set x=1,z=1 "
    set code=code_" if x=1 { set y=1 } "
    set code=code_" elseif x=2 { "
    set code=code_"   if z=1 { set y=2 } "
    set code=code_"   elseif z=2 { set y=3 } "
    set code=code_" } else { set y=3 } "
    set code=code_" write y"
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),1)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)
    do $$$AssertEquals(..flattenWarnings(element,analyse,.atoms)," write y:VUNDEF")
}

Method TestVariableUndefDataCheck()
{
    Set code=" "
    set code=code_" if $d(x) { write y } "
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals(..flattenWarnings(element,analyse,.atoms)," write y:VUNDEF")
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),0)
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0)

    Set code=" "
    set code=code_" if $d(y) { write y } "
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals(..flattenWarnings(element,analyse,.atoms),"") ; NO WARNINGS
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0) ; y is not set but y does exsit for duration of the if

    Set code=" "
    set code=code_" if $g(y)'="" { write y } "
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals(..flattenWarnings(element,analyse,.atoms),"") ; NO WARNINGS
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),0) ; y is not set but y does exsit for duration of the if
    
    Set code=" "
    set code=code_" if $d(x,y)'="" { write y } "
    Set element=..parse(code,"CosCodeBlock","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)
    do $$$AssertEquals(..flattenWarnings(element,analyse,.atoms),"") ; NO WARNINGS
    Do $$$AssertEquals(analyse.isDefinedAtDepth("x",1,1),0) ; x not defined as its not set
    Do $$$AssertEquals(analyse.isDefinedAtDepth("y",1,1),1) ; y is set by second param of $d
    
}

Method TestDirectiveDimItem()
{
    Set code="#dim p1 as PXW.DEV.Element"
    Set element=..parse(code,"CosDirective","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)

    Do $$$AssertEquals(analyse.DimmedTypes("p1"),"PXW.DEV.Element")

    ;---------------------
    Set code="#dim p1,p2 as PXW.DEV.Element"
    Set element=..parse(code,"CosDirective","PXW.DEV.BNF.Run.COS")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)

    Do $$$AssertEquals(analyse.DimmedTypes("p1"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.DimmedTypes("p2"),"PXW.DEV.Element")
}

Method TestMethodSetBasic()
{
    Set code="method mName() { s p1=1,$p(p2,""."",3)=p1,(p3,p4)=p2 }"
    Set element=..parse(code,"ClassMethod","PXW.DEV.BNF.Run.ClassDefinition")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)

    ; no types can be derived
    Do $$$AssertEquals($GET(analyse.VariablesTypes("p1")),"%Library.DataType")
    Do $$$AssertEquals($GET(analyse.VariablesTypes("p2")),"")
    Do $$$AssertEquals($GET(analyse.VariablesTypes("p3")),"")
    Do $$$AssertEquals($GET(analyse.VariablesTypes("p4")),"")

    ; variables have been set
    Do $$$AssertEquals($DATA(analyse.VariablesSet("p1")),1)
    Do $$$AssertEquals($DATA(analyse.VariablesSet("p2")),1) 
    Do $$$AssertEquals($DATA(analyse.VariablesSet("p3")),1)
    Do $$$AssertEquals($DATA(analyse.VariablesSet("p4")),1)

    ; variables have been used
    Do $$$AssertEquals($DATA(analyse.VariablesUsed("p1")),10)
    Do $$$AssertEquals($DATA(analyse.VariablesUsed("p2")),10)
    Do $$$AssertEquals($DATA(analyse.VariablesUsed("p3")),0)
    Do $$$AssertEquals($DATA(analyse.VariablesUsed("p4")),0)
}

Method TestMethodSetTypesFormal()
{
    Set code="method mName(p1 as PXW.DEV.Element) { w p1.type s p2=p1,(p3,p4)=p2 }"
    Set element=..parse(code,"ClassMethod","PXW.DEV.BNF.Run.ClassDefinition")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)

    ; the variable passed in is Dimmed, the others are not
    Do $$$AssertEquals(analyse.DimmedTypes("p1"),"PXW.DEV.Element")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p2")),"")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p3")),"")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p4")),"")

    ; all variables should end up as the same type
    Do $$$AssertEquals(analyse.VariablesTypes("p1"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p2"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p3"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p4"),"PXW.DEV.Element")
}

Method TestMethodSetTypesHHclass()
{
    Set code="method mName() { s p1=##class(PXW.DEV.Element).%New() w p1.type s p2=p1,(p3,p4)=p2 }"
    Set element=..parse(code,"ClassMethod","PXW.DEV.BNF.Run.ClassDefinition")
    Set analyse=##class(PXW.DEV.BNF.Analyse.COS).%New()
    Set analyse.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace("LOCAL_USER")
    Do analyse.checkElement(element)

    ; none dimmed
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p1")),"")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p2")),"")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p3")),"")
    Do $$$AssertEquals($GET(analyse.DimmedTypes("p4")),"")

    ; all variables should end up as the same type
    Do $$$AssertEquals(analyse.VariablesTypes("p1"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p2"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p3"),"PXW.DEV.Element")
    Do $$$AssertEquals(analyse.VariablesTypes("p4"),"PXW.DEV.Element")
}

/// s a=##class(PXW.DEV.UnitTests.BNF.TestCOSAnalyse).parse("lab s x=1","CodCodeBlock")
ClassMethod parse(text As %String, method As %String = "CosCodeBlock", class As %String = "PXW.DEV.BNF.Run.COS") As PXW.DEV.Element
{
    #dim x as PXW.DEV.BNF.super
    Set element=##class(PXW.DEV.Element).%New()
    Set %section=element
    ;Set x=$SYSTEM.OBJ.New(class)
    Set x=$CLASSMETHOD(class,"%New")
    Set x.stream=##class(PXW.DEV.InputStream).NewString(text)
    Set ok=$METHOD(x,method,element)
    If 'x.stream.EOF() $$$ThrowStatus($$$ERROR(5001,"Unfinished parse "))
    If 'ok $$$ThrowStatus($$$ERROR(5001,"Method "_method_" returned "_ok))
    set recover=element.findFirstElementByType("recover",1)
    if $ISOBJECT(recover) $$$ThrowStatus($$$ERROR(5001,"recover during parse:"_recover.ToString(" ")))
    Quit element
}
ClassMethod flattenWarnings(Element As PXW.DEV.Element,Analyser as PXW.DEV.BNF.Analyse.COS, byref  AtomList,currentCommand as %String="") As %String
{
	#dim a as PXW.DEV.Atom
	#dim e as PXW.DEV.Element
	
 	Set akey=""
	Set list=""
	; if this element contains more than one thing
	; we need to make a virtual atom that has the element type
	For  {
		Set a=Element.partsGetNext(.akey)
		Quit:akey="" 
 
        i a.IsElement,$p(a.type,":",1)="CosCommand" {
            s currentCommand=a.ToString(" ")
        }
        s warn=$g(Analyser.ElementWarnings(+a))
        if warn'="" {
            Set AtomList($INCREMENT(AtomList))=a
            Set AtomList(AtomList,"warn")=warn
            s list=list_$s(list="":"",1:" || ")_currentCommand_":"_$p(warn,":",1)
        }

        If a.IsElement {
            s list=list_$s(list="":"",1:" || ")_..flattenWarnings(a,Analyser,.AtomList,currentCommand)
        }	
	}
    Quit list
}

}
