module Rater
  class EloRater
    DefaultValue = 1000

    def default_attributes
      { value: DefaultValue }
    end

    def description
      "Elo (1v1 only)"
    end

    def validate_game game
      if game.min_number_of_teams != 2 ||
         game.max_number_of_teams != 2 ||
         game.min_number_of_players_per_team != 1 ||
         game.max_number_of_players_per_team != 1
        game.errors.add(:rating_type, "Elo can only be used with 1v1 games")
      end
    end

    def update_ratings game, teams
      winning_teams = teams.select{|team| team.rank == Team::FIRST_PLACE_RANK}

      if winning_teams.size > 1
        first_rating, second_rating = winning_teams
          .map(&:players)
          .map(&:first)
          .map{ |player| player.ratings.find_or_create(game) }

        first_elo = to_elo(first_rating)
        second_elo = to_elo(second_rating)

        first_elo.plays_draw(second_elo)
      else
        winner = winning_teams.first.players.first
        loser = teams.detect{|team| team.rank != Team::FIRST_PLACE_RANK}.players.first

        first_rating = winner.ratings.find_or_create(game)
        second_rating = loser.ratings.find_or_create(game)

        first_elo = to_elo(first_rating)
        second_elo = to_elo(second_rating)

        first_elo.wins_from(second_elo)
      end

      _update_rating_from_elo(first_rating, first_elo)
      _update_rating_from_elo(second_rating, second_elo)
    end

    def to_elo rating
      Elo::Player.new(
        rating: rating.value,
        games_played: rating.player.results.where(game_id: rating.game.id).count,
        pro: rating.pro?
      )
    end

    def _update_rating_from_elo(rating, elo)
      Rating.transaction do
        rating.update!(value: elo.rating, pro: elo.pro?)
        rating.history_events.create!(value: elo.rating)
      end
    end
  end

  class TrueSkillRater
    DefaultValue = 0
    DefaultMean = 25
    DefaultDeviation = 25.0/3.0

    def default_attributes
      { value: DefaultValue, trueskill_mean: DefaultMean, trueskill_deviation: DefaultDeviation }
    end

    def description
      "Trueskill"
    end

    def validate_game game
    end

    def update_ratings game, teams
      model = OpenSkill::Models::PlackettLuce.new(mu: DefaultMean, sigma: DefaultDeviation)

      sorted_teams = teams.sort_by(&:rank)

      ratings_by_team = sorted_teams.map do |team|
        team.players.map { |player| player.ratings.find_or_create(game) }
      end

      openskill_by_team = ratings_by_team.map do |ratings|
        ratings.map { |rating| to_openskill(rating, model) }
      end

      ranks = sorted_teams.map(&:rank)

      updated = model.calculate_ratings(openskill_by_team, ranks: ranks)

      ratings_by_team.each_with_index do |ratings, team_idx|
        ratings.each_with_index do |rating, player_idx|
          _update_rating_from_openskill(rating, updated[team_idx][player_idx])
        end
      end
    end

    def to_openskill rating, model = OpenSkill::Models::PlackettLuce.new(mu: DefaultMean, sigma: DefaultDeviation)
      model.create_rating(
        mu: rating.trueskill_mean,
        sigma: rating.trueskill_deviation
      )
    end

    def _update_rating_from_openskill rating, openskill
      Rating.transaction do
        attributes = { value: ((openskill.mu - (3.0 * openskill.sigma)) * 100).floor,
                       trueskill_mean: openskill.mu,
                       trueskill_deviation: openskill.sigma }
        rating.update! attributes
        rating.history_events.create! attributes
      end
    end
  end
end