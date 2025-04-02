class NotesController < ApplicationController
    def all
        @notes = current_user.database do
            Note.all.pluck(:id, :title)
        end
    end
    def create
        @note = current_user.database do
            Note.create(params.permit(:title, :body))
        end
        return render :new, status: :bad_request if @note.errors.any?
        redirect_to "/notes/#{@note.id}"
    end
    def show
        @note = current_user.database do
            Note.find params[:id]
        end
    end
end