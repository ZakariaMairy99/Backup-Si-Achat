import { LightningElement, track } from 'lwc';

export default class LwcTestVoiture extends LightningElement {
    @track clickedParts = [];
    @track infoCards = [];
    parts = [];
    nbrChoc = 0;
    showChoc = false;
    Motif = '';
    motifVal='';
    // maroua bayad

    selectedParts = ["10- Rétroviseur Droit", "7- Avant Gauche"];

    connectedCallback() {
        // let _parts = [];
        setTimeout(() => {
            this.selectedParts.forEach(part => {
                let domPart = this.template.querySelector(`path[data-value="${part}"]`);
                
                this.onclickPart({
                    target: domPart
                });
                console.log("info cards", JSON.stringify(this.infoCards));
            });

        }, 1);
    }

    renderedCallback() {
        if (!this.stylesLoaded) {
            this.loadStyles();
            this.stylesLoaded = true;
        }
    }

    loadStyles() {
        const style = document.createElement('style');
        style.innerText = `
            .car {
                width: 100%;
                max-width: 800px;
                margin: 0 auto;
            }
            .container {
                margin-top: 20px;
            }
            .info-container {
                display: flex;
                flex-wrap: wrap;
                /*gap: 10px;*/
                justify-content: center;
            }
            .info {
                font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, 'Open Sans', 'Helvetica Neue', sans-serif;
                padding: 12px;
                display: flex;
                flex-direction: column;
                align-items: center;
                justify-content: space-between;
                background: #FFF;
                border-radius: 8px;
                color: #FF0000;
                box-shadow: rgba(237, 49, 49, 0.863) 0px 0px 0px 3px;
                width: 150px;
            }
            .info__title {
                font-weight: 500;
                font-size: 14px;
                margin-bottom: 8px;
            }
            .info__close {
                cursor: pointer;
                width: 20px;
                height: 20px;
            }
            .info__close path {
                fill: #fff;
            }
        `;
        this.template.querySelector('.container').appendChild(style);
    }

    showDetails = false;
    // onclickPart(event) {
    //     try {
    //         const type = event.target.getAttribute('data-type');
    //         console.log('type : ' + type);
    //         let _part = {};
    //         let partId = "";
    //         if(type == "div"){
    //             const myPartId = this.template.querySelector("path[data-value='13- Toit de voiture']");
    //             // partId = event.target.getAttribute('data-id');
    //             partId = myPartId.id;

    //             console.log("path : "+partId);
    //         } else if(type == "svg"){
    //             partId = event.target.parentElement.getAttribute("data-id");
    //         } else {
    //             partId = event.target.id;
    //         }
    //         console.log(partId);
    //         _part.id = partId;
            
    //         const partval = this.template.querySelector(`#${partId}`).getAttribute('data-value');
    //         const part = this.template.querySelector(`#${partId}`);
    //         _part.val = partval;

    //         if (this.clickedParts.includes(partval)) {
    //             part.style.fill = "";
    //             part.style.fillOpacity = "0";
    //             const index = this.clickedParts.indexOf(partval);
    //             if (index > -1) {
    //                 this.clickedParts.splice(index, 1);
    //             }
    //             this.removeInfoCard(partval);
    //         } else {
    //             part.style.fill = "#FF000099";
    //             part.style.fillOpacity = "0.6";
    //             this.clickedParts.push(partval);
    //             this.addInfoCard(partval);
    //         }

    //         this.showDetails = this.infoCards.length > 0;
    //         this.showDetails = this.parts.length > 0;
    //         const car = this.template.querySelector('.my-car-container');
    //         const details = this.template.querySelector('.my-details-container');

    //         if(this.showDetails){
    //             car.classList.remove('car-initial');
    //             car.classList.add('car-with-details');

    //             details.classList.remove('details-empty');
    //             details.classList.add('details-not-empty');
    //         }
    //         else {
    //             car.classList.remove('car-with-details');
    //             car.classList.add('car-initial');

    //             details.classList.remove('details-not-empty');
    //             details.classList.add('details-empty');
    //         }

    //         // if (this.clickedParts.length == 0) {
    //         //     this.Motif = '';
    //         // }

    //         console.log('clicked Parts : ' + this.clickedParts.join(';'));

    //         this.nbrChoc = this.clickedParts.length;
    //         this.showChoc = this.nbrChoc > 0;

    //         const dataToSend = {
    //             clickedParts: this.clickedParts.join(';'),
    //             Motif: this.Motif
    //         };
    //         this.omniUpdateDataJson(dataToSend);
    //     } catch (e) {
    //         console.error('Error in onclickPart:', e);
    //     }
    // }

    onclickPart(event) {
        try {
            const type = event.target.getAttribute('data-type');
            const partval = event.target.getAttribute('data-value');
            console.log('type : ' + type);
            console.log('data val : ' + partval);
            let _part = {};
            if(type == "div"){
                const myPartId = this.template.querySelector(`path[data-value='${partval}']`);
                console.log("myPartId : ", myPartId.id);
                
                _part.id = myPartId.id;

                // console.log("path : "+partId);
            } else {
                _part.id = event.target.id;
            }
            console.log(_part.id);
            // _part.id = partId;

            
            // const partval = this.template.querySelector(`#${_part.id}`).getAttribute('data-value');
            const part = this.template.querySelector(`#${_part.id}`);
            _part.val = partval;



            
            
            const index = this.parts.findIndex(p => p.id == _part.id);
            console.log("part id :", _part.id);
            console.log("part val :", partval);
            console.log("index :", index);
            if (this.parts.some(p => p.id == _part.id)) {
                part.style.fill = "";
                part.style.fillOpacity = "0";
                if (index > -1) {
                    this.parts.splice(index, 1);
                }
                this.removePart(_part);
            } else {
                part.style.fill = "#FF000099";
                part.style.fillOpacity = "0.6";
                this.addPart(_part);
            }


            this.showDetails = this.parts.length > 0;
            const car = this.template.querySelector('.my-car-container');
            const details = this.template.querySelector('.my-details-container');

            if(this.showDetails){
                car.classList.remove('car-initial');
                car.classList.add('car-with-details');

                details.classList.remove('details-empty');
                details.classList.add('details-not-empty');
            }
            else {
                car.classList.remove('car-with-details');
                car.classList.add('car-initial');

                details.classList.remove('details-not-empty');
                details.classList.add('details-empty');
            }

            console.log('clicked Parts : ' + this.clickedParts.join(';'));

            this.nbrChoc = this.parts.length;
            this.showChoc = this.nbrChoc > 0;

            const dataToSend = {
                clickedParts: this.parts.map(e => e.val).join(';'),
                Motif: this.Motif
            };
            this.omniUpdateDataJson(dataToSend);
        } catch (e) {
            console.error('Error in onclickPart:', e.messsage);
        }
    }

    addInfoCard(partval) {
        if (!this.infoCards.includes(partval)) {
            this.infoCards = [...this.infoCards, partval];
        }
    }
    addPart(part) {
        if (!this.parts.some(e => e.id === part.id)) {
            this.parts = [...this.parts, part];
        }
    }

    removeInfoCard(partval) {
        this.infoCards = this.infoCards.filter(card => card !== partval);
    }

    removePart(part) {
        // if (!this.parts.some(e => e.id === part.id)) {
        //     this.parts = [...this.parts, part];
        // }
        this.infoCards = this.infoCards.filter(p => part.is !== part.id);
    }

    handleCloseCard(event) {
        const partval = event.currentTarget.dataset.partval;
        this.removeInfoCard(partval);
        const part = this.template.querySelector(`[data-value="${partval}"]`);
        if (part) {
            part.style.fill = "";
            part.style.fillOpacity = "0";
        }
        const index = this.clickedParts.indexOf(partval);
        if (index > -1) {
            this.clickedParts.splice(index, 1);
        }
    }

    MotifVal(event) {
        try{
            this.Motif = event.target.value;
            this.motifVal = this.Motif
            const dataToSend = {
                Motif: this.Motif,
                clickedParts: this.parts.map(m => m.val).join(';')
            };
            console.log(this.Motif);
            
            // this.omniUpdateDataJson(dataToSend);
        }
        catch(e){
            console.error('Error in onclickPart:', e.message);
        }
    }
}