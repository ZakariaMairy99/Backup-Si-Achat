import { LightningElement, track, api } from 'lwc';

export default class LwcPaginator extends LightningElement {

    //to disable/enable the buttons(eg. When we are on the first page, previous button should be disabled)
    @api nbrOfEntsPerPage;
    @api nbrTotalDesEntreprises;
    @track pages = [];
    @track currentPage = 1;
    @track nbrTotalDesPage = 1;
    @track morePageLoading = false;

    get du() {
        return (this.nbrOfEntsPerPage * this.currentPage) - (this.nbrOfEntsPerPage - 1);
    }

    get a() {
        let nbr = (this.nbrOfEntsPerPage * this.currentPage);
        if (nbr > this.nbrTotalDesEntreprises)
            return this.nbrTotalDesEntreprises;
        else return nbr;
    }

    get precedentClass() {
        if (this.currentPage === 1 || this.pages.length < 0) return "isDisabled";
    }

    get suivantClass() {
        if (this.currentPage === this.pages.length || this.pages.length < 0) return "isDisabled";
    }
    get isShowinfirst() {
        if (this.currentPage <= 4) return true;
        else return false;
    }
    get isShowinLast() {
        if (this.currentPage >= this.nbrTotalDesPage - 3) return true;
        else return false;
    }
    get isShowinMiddle() {
        if (!this.isShowinfirst && !this.isShowinLast) return true;
        else return false;
    }

    get numberOfPages() {
        let nbr = this.nbrTotalDesEntreprises / this.nbrOfEntsPerPage;
        let nbrOfPages = Math.ceil(nbr);
        this.nbrTotalDesPage = nbrOfPages;
        let pages = [];
        var i;


        if (this.nbrTotalDesPage >= 10) {

            if (this.isShowinfirst) {
                for (i = 1; i <= 5; i++) {
                    pages.push({ offset: i, class: "" });
                }
                pages.push({ offset: '...', class: "isDisabled" });
                pages.push({ offset: nbrOfPages, class: "" });
                pages[this.currentPage - 1].class = "active";

            } else if (this.isShowinLast) {
                pages.push({ offset: '1', class: "" });
                pages.push({ offset: '...', class: "isDisabled" });
                for (i = this.nbrTotalDesPage - 4; i <= this.nbrTotalDesPage; i++) {
                    pages.push({ offset: i, class: "" });
                }

                pages[pages.length - (this.nbrTotalDesPage - this.currentPage) - 1].class = "active";
            } else if (this.isShowinMiddle) {
                pages.push({ offset: '1', class: "" });
                pages.push({ offset: '...', class: "isDisabled" });

                pages.push({ offset: this.currentPage - 1, class: "" });
                pages.push({ offset: this.currentPage, class: "active" });
                pages.push({ offset: this.currentPage + 1, class: "" });

                pages.push({ offset: '...', class: "isDisabled" });
                pages.push({ offset: nbrOfPages, class: "" });

            }
        } else {
            for (i = 1; i <= nbrOfPages; i++) {
                pages.push({ offset: i, class: "" });
            }
            pages[this.currentPage - 1].class = "active";
            this.pages = pages;
        }

        return pages;
    }

    handlePageChange(event) {
        let fireEvent = false;
        let page = event.target.name;
        if (page === "Precedent") {
            if (this.currentPage !== 1) {
                this.currentPage--;
                fireEvent = true;
            } else return;

        } else if (page === "Suivant") {
            if (this.currentPage !== this.pages.length) {
                this.currentPage++;
                fireEvent = true;
            } else return;
        } else if (page === "...") {
            return;
        } else {
            let pageInt = parseInt(page);
            if (this.currentPage !== pageInt) {
                this.currentPage = pageInt;
                fireEvent = true;
            }
        }
        if (fireEvent) {
            let currPage = this.currentPage;
            let from = this.du;
            let to = this.a;
            const event = new CustomEvent("currentpagechange", {
                detail: {
                    data: { currPage, from, to },
                }
            });
            this.dispatchEvent(event);
        }
    }



}