({
	doInit : function(component, event, helper) {
		helper.doInit(component, event, helper);
		if(component.get('v.openModelDefault')){
			component.set('v.panelString','') ;
		}
	},
	openAccordion : function(component, event, helper) {
		component.set('v.openAccord', true);
	},
	accordionClick : function(component, event) {
		/*
        const accordion = document.querySelector('.accordion');
            //alert(accordion);

		
		alert('function');
		accordion.classList.toggle("active");
		var panel = accordion.nextElementSibling;
		alert(panel.style.maxHeight);
		if (panel.style.maxHeight) {
			panel.style.maxHeight = null;
		} else {
			panel.style.maxHeight = panel.scrollHeight + "px";
		}
		*/
		let accordion = component.find("accordion");
		let panel = component.find("panel");
		$A.util.toggleClass(accordion, "active");
		$A.util.toggleClass(panel, "activePanel");
		//const panel = document.querySelector('.panel');
		//
		//alert('karam');
		//var panel = accordion.nextElementSibling;
		//alert(panel.style.maxHeight);
		/*
		if (panel.style.maxHeight) {
			panel.style.maxHeight = null; 
		} else { 
			panel.style.maxHeight = panel.scrollHeight + "px";
		}
		*/
	
          
    }
})