include PXW.DEV.BNF.ElementMacros

/// <P>The base class for groups of atoms that make up an element.</P>
/// <P>Elements can be subclassed to store extra data.</P>
/// <P>Elements should be subclassed for recognition of what type of 
///    code they relate to.</P>
Class PXW.DEV.Element Extends PXW.DEV.Particle
{

Property type As %String;

property IsElement as %Boolean [ InitialExpression = 1];

/// property parts as temp.mylist;
/// Property parts As list Of PXW.DEV.Particle [ Private ];
Method AddPart(Part As PXW.DEV.Particle)
{
	;$$$DEBUG("Adding "_Part.%ClassName(1)_":"_Part.type_":"_$zconvert(Part.ToString(),"O","JSON")_":"_$s(Part.IsAtom:Part.line_","_Part.col,1:""))
	;d ..parts.Insert(Part)
	; this is faster than the list of objects - not much, 20%, but on dealing with millions of things its something
	;Set %PXWparts(+$THIS,$INCREMENT(%PXWparts(+$THIS)))=Part
	$$$ELEMENTPARTADDInternal($THIS,Part)
}

/* The parts methods are all written for maximum speed. There is very 
   little error checking.
*/

Method partsGetAt(key As %Integer) As PXW.DEV.Particle
{
	Quit $$$ElementPartsGetAtInternal($THIS,key)
}

Method partsGetNext(ByRef key As %Integer) As PXW.DEV.Particle
{
	#dim part as PXW.DEV.Particle
	Set key=$ORDER(%PXWparts(+$THIS,key),1,part)
	Quit $SELECT(key'="":part,1:"")
}

Method partsGetPrevious(ByRef key As %Integer) As PXW.DEV.Particle
{
	#dim part as PXW.DEV.Particle
	Set key=$ORDER(%PXWparts(+$THIS,key),-1,part)
	Quit $SELECT(key'="":part,1:"")
}

/// <P>Returns the count of parts, or rather the last key number used.</P>
/// <P>Keys can be added or removed at any time so be careful of this changing.</P>
Method partsCount() As %Integer
{
	Quit $$$ElementPartsCountInternal($THIS)
}

/// Copy all the parts from the source element into the current element, adding to the end of the parts (not replacing)
Method partsCopy(Source As PXW.DEV.Element)
{
	$$$ELEMENTPARTCOPYInternal($THIS,Source)
	;Set src=+Source,this=+$THIS,c2=$GET(%PXWparts(this))
	;For i=1:1:%PXWparts(src) Set %PXWparts(this,$INCREMENT(c2))=%PXWparts(src,i)
	;Set %PXWparts(this)=c2
}

/// <P>Remove all parts</P>
Method partsClear()
{
	Kill:$DATA(%PXWparts(+$THIS)) %PXWparts(+$THIS)
}

/// <P>Remove a part.</P>
/// <P>The key sequence is not changed because if Nexting though and the keys move 
/// then the loop will be messed up.</P>
/// <P>This very rarely used.</P>
Method partsRemove(key As %Integer)
{
	Kill:key'="" %PXWparts(+$THIS,key)
}

/// <P>Replace a part with another.</P>
Method partsReplace(oldElement As PXW.DEV.Element, newElement As PXW.DEV.Element) As %Boolean
{
	Set this=+$THIS,replaced=0
	For i=1:1:$GET(%PXWparts(this)) {
		Set part=%PXWparts(this,i)
		If part=oldElement {
			Set %PXWparts(this,i)=newElement,replaced=1
		}
	}
	Quit replaced
}

/// <P>Resequence the part keys.</P>
/// <P>Useful if parts have been removed.</P>
method partsResequence() {
	Merge original=%PXWparts(+$THIS)
	Kill %PXWparts(+$THIS) 
	Set key="",newkey=0
	For {
		Set key=$ORDER(original(key),1,part)
		Quit:key=""
		Set %PXWparts(+$THIS,$INCREMENT(newkey))=part
	}
	Set:newkey>0 %PXWparts(+$THIS)=newkey
}

Method %OnClose() As %Status
{
	Kill:$DATA(%PXWparts(+$THIS)) %PXWparts(+$THIS)
	Quit $$$OK
}

Method GetString(Part As PXW.DEV.Element) As %String
{
	If $ISOBJECT(Part) Quit Part.ToString(0)
	Quit ""
}

Method ToString(wspace As %String = "") As %String
{
	#dim a as PXW.DEV.Particle

	Set str=""
	For akey=1:1:$$$ElementPartsCount($THIS) {
		Set a=$$$ElementPartsGetAt($THIS,akey)
		Set str=str_a.ToString(wspace)
	}
	
	Quit str
}

/// Return the value of the atoms without following paths to any elements
Method ToStringAtomsOnly(wspace As %String = "") As %String
{
 
	#dim a as PXW.DEV.Atom
	#dim e as PXW.DEV.Element
	
	Set str=""
	Set akey=""
	For  {
		Set a=..partsGetNext(.akey)
		Quit:akey=""

		If a.IsAtom Set str=str_a.ToString(wspace)
	}
	Quit str
}

Method write(indent As %String = "")
{
	Set akey=""
	;Write ($JUSTIFY($LENGTH(indent),2))_indent_"Element="_..type_" "_..%ClassName(1)_" @"_+$THIS,!
	Write ($JUSTIFY($LENGTH(indent),2))_indent_..type_" "_..%ClassName(1),!
	For  {
		Set a=..partsGetNext(.akey)
		Quit:akey=""
		
		Do a.write(indent_".")
	}
}

Method writeFull(indent As %String = "")
{
	Write ($JUSTIFY($LENGTH(indent),2))_indent_"Element="_..type_" "_..%ClassName(1)_" @"_+$THIS,!
	
	Set akey=""
	For  {
		Set a=..partsGetNext(.akey)
		Quit:akey=""
		
		Do a.writeFull(indent_".")
	}
}

Method writeDebug(indent As %String = "")
{
	;$$$DEBUG(($JUSTIFY($LENGTH(indent),2))_indent_"Element="_..type_" "_..%ClassName(1)_" @"_+$THIS)
	$$$DEBUG(($JUSTIFY($LENGTH(indent),2))_indent_..type_" "_..%ClassName(1))
	Set akey=""
	For  {
		Set a=..partsGetNext(.akey)
		Quit:akey=""

		Do a.writeDebug(indent_".")
	}
}

Method writeDebugFull(indent As %String = "")
{
	$$$DEBUG(($JUSTIFY($LENGTH(indent),2))_indent_"Element="_..type_" "_..%ClassName(1)_" @"_+$THIS)
	Set akey=""
	For  {
		Set a=..partsGetNext(.akey)
		Quit:akey=""
		
		Do a.writeDebugFull(indent_".")
	}
}

Method LastAtom() As PXW.DEV.Atom
{
	#dim element as PXW.DEV.Element
	#dim atom as PXW.DEV.Atom
	Set part=..partsGetAt(..partsCount())
	If $ISOBJECT(part),part.IsElement Set element=part Quit element.LastAtom()
	Set atom=part
	Quit atom
}

Method FirstAtom() As PXW.DEV.Atom
{
	#dim element as PXW.DEV.Element
	#dim atom as PXW.DEV.Atom
	Set part=..partsGetAt(1)
	If $ISOBJECT(part),part.IsElement Set element=part Quit element.FirstAtom()
	Set atom=part
	Quit atom
}

Method findFirstElementByType(Type As %String, deep As %Boolean = 1) As PXW.DEV.Element
{
	#dim ele,founda as PXW.DEV.Element

	Set uType=$$$UPPER(Type)
	Set found=""
	If deep {
		If $$$UPPER(..type)=uType {
			Set found=$THIS
		} Else {
			For i=1:1:..partsCount() {
				Set ele=..partsGetAt(i)
				If ele.IsElement {
					Set found=ele.findFirstElementByType(Type,deep)
					If $ISOBJECT(found) Quit ; quit loop
				}
			}
		}
	} Else {
		For i=1:1:$$$ElementPartsCount($THIS) {
			Set ele=$$$ElementPartsGetAt($THIS,i)
			If ele.IsElement,$$$UPPER(ele.type)=uType {
				Set found=ele
				Quit ; loop
			}
		}
	}
	Quit found
}

Method findNextElement(ByRef key As %Integer) As PXW.DEV.Element
{
	#dim ele as PXW.DEV.Element
	Do {
		Set ele=..partsGetNext(.key)
	 	If key="" Quit 
	} While 'ele.IsElement 
	Quit ele
}

Method countElements() As %Integer
{
	Set count=0,k=""
	While $ISOBJECT(..findNextElement(.k)) {
		Set count=count+1
	}
	Quit count
}

/// deep = 0 means look only at the children of this object
/// deep = 1 means go deep until we find what we need but do not go deeper
/// deep = 2 means go through ALL paths finding all elements of that type
Method findElementsByType(Type As %String, ByRef OutputList As %Library.ListOfObjects(ELEMENTTYPE = "PXW.DEV.Element"), deep As %Boolean = 2)
{
	#dim ele as PXW.DEV.Element
	
	Set uType=$$$UPPER(Type)
	If deep=2 {
		If $$$UPPER(..type)=uType {
			If '$ISOBJECT($GET(OutputList)) { 
				Set OutputList=##class(%Library.ListOfObjects).%New()
			}
			Do OutputList.Insert($THIS)
		}
		For i=1:1:..partsCount() {
			Set ele=..partsGetAt(i)
			If ele.IsElement {
				Do ele.findElementsByType(Type,.OutputList,2)
			}
		}
	} ElseIf deep=1 {
		Set godeeper=1
		If $$$UPPER(..type)=uType {
			If '$ISOBJECT($GET(OutputList)) { 
				Set OutputList=##class(%Library.ListOfObjects).%New()
			}
			Do OutputList.Insert($THIS)
			Set godeeper=0
		}
		If godeeper {
			For i=1:1:..partsCount() {
				Set ele=..partsGetAt(i)
				If ele.IsElement {
					Do ele.findElementsByType(Type,.OutputList,1)
				}
			}
		}
	} Else {
		For i=1:1:..partsCount() {
			Set ele=..partsGetAt(i)
			If ele.IsElement,$$$UPPER(ele.type)=uType {
				If '$ISOBJECT($GET(OutputList)) { 
					Set OutputList=##class(%Library.ListOfObjects).%New()
				}
				Do OutputList.Insert(ele)				
			}
		}
	}
}

/// Use an XPath type syntax to navigate
/// eg https://www.w3schools.com/xml/xpath_syntax.asp
/// NOT dealing with * for the time being, it makes life complicated, and we should know our own paths
/// only supports 1 condition level check (because its all based on PIECES)
///  eg; p1/p2[sub1=xxx] is ok
///      p2/p2[sub1/sup2=xxx] will not work
/// This is relatively slow. Might be better to go for findElementByType for simpler structures.
Method findElementsXPath(Path As %String, ByRef OutputList As %Library.ListOfObjects(ELEMENTTYPE="PXW.DEV.Element"))
{
	#dim item1 as PXW.DEV.Element
	$$$DEBUGMethodBegin
	; find everything on the first step of the path
	Set pathList=$LISTFROMSTRING(Path,"/")
	Set stepI=0
	If $LISTNEXT(pathList,stepI,step1) {
		Set stepField=$PIECE(step1,"[",1),stepCondition=$PIECE($PIECE(step1,"[",2,*),"]",1)
		Set list1=""
		Do ..findElementsXPathCondition(stepField,stepCondition,.list1)
		
		; go along each step after and find all the sub elements that are in the previous list
		; each time we go along the steps we use the output of the previous step as the input of
		; of the next search
		; list1 from above builds list2, list1 is reset to list2 and it runs again
		; if the step is * this means anything will do (look deep)
		; otherwise just look a the next level
		If list1 {
			;Set stepI=stepI+1
			;For si=stepI:1:$LENGTH(Path,"/") {
			;	Set step2=$PIECE(Path,"/",si)
			While $LISTNEXT(pathList,stepI,step2) {
				Set list2=""
				If list1 {
					Set stepField=$PIECE(step2,"[",1),stepCondition=$PIECE($PIECE(step2,"[",2,*),"]",1)
					For i=1:1:list1.Count() {
						$$$DEBUG($$$debugFormat("Step={i}, stepField={stepField}, stepCondition={stepCondition}"))
						Set item1=list1.GetAt(i)
						Do item1.findElementsXPathCondition(stepField,stepCondition,.list2)		
					}
				}
				Set list1=list2
			}
		}
	}
	; the logic above is confusing me, below feels wrong, but I want to ADD to the output list if there is already one
	; meaning the the function is called twice with the same .outputlist on the caller all the elements are added together.
	If list1,$GET(OutputList) {
		For i=1:1:list1.Count() { 
			Do OutputList.Insert(list1.GetAt(i))
		}
	} ElseIf $GET(list1) {
		Set OutputList=list1
	}
	$$$DEBUG("OuputList.Count()="_$SELECT($GET(OutputList):OutputList.Count(),1:"UNDEFINDED"))
	$$$DEBUGMethodEnd
}
/// Condition only supports = at the moment
Method findElementsXPathCondition(Type As %String, Condition As %String, ByRef OutputList As %Library.ListOfObjects)
{
	$$$DEBUGMethodBegin
	;$$$DEBUG($$$debugFormat("Type={Type}, Condition={Condition}, OutputList={OutputList}"))
	Set condfield=$PIECE(Condition,"=",1)
	Set condvalue=$PIECE(Condition,"=",2,*)
	Set uType=$$$UPPER(Type)
	For i=1:1:$$$ElementPartsCount($THIS) {
		Set ele=$$$ElementPartsGetAt($THIS,i)
		If ele.IsElement,$$$UPPER(ele.type)=uType {
			If 'OutputList { 
				Set OutputList=##class(%Library.ListOfObjects).%New()
			}
			If condfield'="" {
				Set itemstocheck=""
				Do ele.findElementsXPath(condfield,.itemsToCheck)
				Set ok=1
				If itemstocheck {
					For j=1:1:itemsToCheck.Count() {
						Set condE=itemsToCheck.GetAt(j)
						Set value=condE.ToString()
						If value'=condvalue {
							Set ok=0
						}
					}
				}
				If ok {
					;$$$DEBUG("Inserting(a):"_uType)
					Do OutputList.Insert(ele)
				}
			} Else {
				;$$$DEBUG("Inserting(b):"_uType)
				Do OutputList.Insert(ele)
			}
		}
	}
	$$$DEBUGMethodEnd
}

Method %OnNew(type As %String) As %Status
{
	Set:$DATA(type) ..type=type
	Quit $$$OK
}

}
