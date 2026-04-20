({
    rerender : function(component, helper){
        this.superRerender();
    },
    afterRender: function (component, helper) {
        this.superAfterRender();
    },
    unrender: function () {
        this.superUnrender();
    }
})