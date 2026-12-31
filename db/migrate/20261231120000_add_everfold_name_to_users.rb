class AddEverfoldNameToUsers < ActiveRecord::Migration[8.1]
  def change
    # The name the player goes by in Everfold, as they told it: the game does not vouch for it.
    add_column :users, :everfold_name, :string
  end
end
