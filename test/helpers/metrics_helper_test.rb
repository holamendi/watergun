require "test_helper"

class MetricsHelperTest < ActionView::TestCase
  test "bytes_of writes both amounts in the unit of the total" do
    assert_equal "9.9 of 16 GB", bytes_of(9.9.gigabytes, 16.gigabytes)
    assert_equal "512 MB of 1 GB", bytes_of(512.megabytes, 1.gigabyte)
    assert_nil bytes_of(nil, 1.gigabyte)
    assert_nil bytes_of(1.gigabyte, nil)
  end

  test "short_time_ago shortens the time and keeps the full date" do
    freeze_time do
      assert_match(/>just now</, short_time_ago(5.seconds.ago))
      assert_match(/>13 min ago</, short_time_ago(13.minutes.ago))
      assert_match(/>3 h ago</, short_time_ago(3.hours.ago))
      assert_match(/>1 day ago</, short_time_ago(30.hours.ago))
      assert_match(/>#{60.days.ago.to_date.to_fs(:long)}</, short_time_ago(60.days.ago))
      assert_match(/title="#{Regexp.escape(3.hours.ago.to_fs(:long))}"/, short_time_ago(3.hours.ago))
    end
  end

  test "short_duration" do
    assert_equal "42 s", short_duration(42.2)
    assert_equal "1 min", short_duration(60)
    assert_equal "1 min 48 s", short_duration(108)
  end

  test "sparkline draws one point for each value on a fixed scale" do
    result = sparkline([0, 25, 100], label: "CPU over 24 hours")

    assert_match(/points="0.0,21.0 45.0,11.0 90.0,1.0"/, result)
    assert_match(/aria-label="CPU over 24 hours"/, result)
  end

  test "sparkline keeps its place in the row without enough values" do
    assert_dom_equal '<span class="sparkline"></span>', sparkline([4], label: "CPU")
  end

  test "meter says when there is no data" do
    assert_match(/48%/, meter(label: "Disk", percent: 47.6))
    assert_match(/No data/, meter(label: "Disk", percent: nil))
  end
end
