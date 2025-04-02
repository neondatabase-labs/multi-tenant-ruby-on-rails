class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.json :database_information

      t.timestamps
    end
  end
end
