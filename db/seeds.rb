# Demo data for DormFix. Every record is found or created by a natural key so
# this file can be run repeatedly with `bin/rails db:seed` without duplicates.

users = {
  lin: User.find_or_create_by!(email: "lin.xiaoyu@dormfix.example") do |user|
    user.name = "Lin Xiaoyu"
    user.role = :student
  end,
  chen: User.find_or_create_by!(email: "chen.mo@dormfix.example") do |user|
    user.name = "Chen Mo"
    user.role = :student
  end,
  wang: User.find_or_create_by!(email: "wang.fang@dormfix.example") do |user|
    user.name = "Wang Fang"
    user.role = :staff
  end,
  liu: User.find_or_create_by!(email: "liu.qiang@dormfix.example") do |user|
    user.name = "Liu Qiang"
    user.role = :staff
  end
}

requests = {}

requests[:sparking_socket] = RepairRequest.find_or_create_by!(
  requester: users[:lin],
  title: "Desk lamp socket sparks"
) do |request|
  request.room = "B3-412"
  request.category = :electrical
  request.description = "The wall socket next to my desk sparks whenever I plug in the lamp. I have stopped using it."
  request.priority = :urgent
  request.status = :open
end

requests[:blocked_drain] = RepairRequest.find_or_create_by!(
  requester: users[:chen],
  title: "Shower drain is blocked"
) do |request|
  request.room = "B3-410"
  request.category = :plumbing
  request.description = "Standing water in the shared shower does not drain after use."
  request.priority = :normal
  request.status = :in_progress
  request.assignee = users[:wang]
end

requests[:loose_ladder] = RepairRequest.find_or_create_by!(
  requester: users[:chen],
  title: "Bunk bed ladder is loose"
) do |request|
  request.room = "A1-208"
  request.category = :furniture
  request.description = "The ladder hooks on the upper bunk are loose and it slips when climbed."
  request.priority = :normal
  request.status = :resolved
  request.assignee = users[:liu]
end

requests[:window_latch] = RepairRequest.find_or_create_by!(
  requester: users[:lin],
  title: "Window latch is broken"
) do |request|
  request.room = "B3-412"
  request.category = :furniture
  request.description = "The right-side latch on the study-room window no longer closes, so the window swings open in the wind."
  request.priority = :low
  request.status = :open
end

requests[:duplicate_wifi] = RepairRequest.find_or_create_by!(
  requester: users[:chen],
  title: "Wi-Fi drops every evening (duplicate)"
) do |request|
  request.room = "B5-301"
  request.category = :network
  request.description = "The connection drops repeatedly after 21:00. I also reported it to the campus network desk, so this repair ticket can be cancelled."
  request.priority = :low
  request.status = :cancelled
end

RepairUpdate.find_or_create_by!(
  repair_request: requests[:blocked_drain],
  author: users[:wang],
  body: "Plumber scheduled for tomorrow at 09:00."
)

RepairUpdate.find_or_create_by!(
  repair_request: requests[:loose_ladder],
  author: users[:liu],
  body: "Replaced two missing bolts and tightened the frame."
)

RepairUpdate.find_or_create_by!(
  repair_request: requests[:loose_ladder],
  author: users[:liu],
  body: "Student confirmed the ladder is stable. Request marked as resolved."
)

puts "Seeded #{User.count} users, #{RepairRequest.count} repair requests and #{RepairUpdate.count} repair updates."
